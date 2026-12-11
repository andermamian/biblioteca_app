import 'dart:collection';

import 'package:flutter/material.dart';

import '../data/datos_ejemplo.dart';
import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';
import '../persistencia/repositorio.dart';
import '../servicios/servicios.dart';

/// Estado de la aplicación: guarda las listas y las reglas para cambiarlas.
///
/// Extiende ChangeNotifier: cada vez que algo cambia llama a
/// notifyListeners() y todas las pantallas que lo observan se redibujan solas.
/// Así los datos están en un solo lugar y las pantallas no se pasan datos
/// entre sí.
class AppState extends ChangeNotifier {
  final List<Libro> _libros = [];
  final List<Estudiante> _estudiantes = [];
  final List<Prestamo> _prestamos = [];

  /// Base de datos. Si es null la app trabaja solo en memoria con los datos
  /// de ejemplo (así se usaba en la Fase 3 y en varias pruebas).
  final Repositorio? _repositorio;

  /// Servicios del dispositivo: cámara/galería y GPS.
  final Servicios servicios;

  /// Mensaje del último error al guardar; la pantalla raíz lo muestra.
  String? errorPersistencia;

  /// Cola de escrituras: se ejecutan una tras otra, en el orden en que el
  /// usuario hizo los cambios.
  Future<void> _cola = Future.value();

  AppState({Repositorio? repositorio, Servicios? servicios})
      : _repositorio = repositorio,
        servicios = servicios ?? Servicios.reales() {
    if (repositorio == null) {
      _libros.addAll(DatosEjemplo.libros());
      _estudiantes.addAll(DatosEjemplo.estudiantes());
      _prestamos.addAll(DatosEjemplo.prestamos(_libros, _estudiantes));
      _sincronizarInventario();
    }
  }

  /// Carga los datos desde SQLite. Se llama una vez al abrir la app.
  Future<void> iniciar() async {
    final repo = _repositorio;
    if (repo == null) return;
    try {
      final datos = await repo.cargar();
      _libros
        ..clear()
        ..addAll(datos.libros);
      _estudiantes
        ..clear()
        ..addAll(datos.estudiantes);
      _prestamos
        ..clear()
        ..addAll(datos.prestamos);
      _sincronizarInventario();
    } on ErrorPersistencia catch (e) {
      errorPersistencia = e.mensaje;
    } catch (_) {
      errorPersistencia = 'No se pudieron leer los datos guardados';
    }
    notifyListeners();
  }

  /// Termina cuando todas las escrituras pendientes ya se hicieron.
  Future<void> esperarGuardado() => _cola;

  /// Quita el mensaje de error (después de mostrarlo).
  void limpiarError() => errorPersistencia = null;

  // EXPONER (Fase 5) ----------------------------------------
  // Palabras clave: cola, escrituras en orden, si falla guarda el mensaje, notifyListeners, la app no se cierra.
  // Decir: "Cada escritura entra a una cola y se ejecuta una tras otra; si una falla, guardo el mensaje y aviso a la pantalla."
  /// Pone una escritura en la cola. Si falla, no rompe la app: guarda el
  /// mensaje en [errorPersistencia] y avisa a las pantallas.
  void _guardar(Future<void> Function(Repositorio repo) escribir) {
    final repo = _repositorio;
    if (repo == null) return;
    _cola = _cola.then((_) async {
      try {
        await escribir(repo);
      } on ErrorPersistencia catch (e) {
        errorPersistencia = e.mensaje;
        notifyListeners();
      } catch (_) {
        errorPersistencia = 'No se pudo guardar en la base de datos';
        notifyListeners();
      }
    });
  }

  // Las pantallas solo pueden leer las listas; para cambiarlas usan los
  // métodos de abajo (así siempre se avisa a las pantallas).
  UnmodifiableListView<Libro> get libros => UnmodifiableListView(_libros);
  UnmodifiableListView<Estudiante> get estudiantes =>
      UnmodifiableListView(_estudiantes);
  UnmodifiableListView<Prestamo> get prestamos =>
      UnmodifiableListView(_prestamos);

  /// Préstamos que todavía no se han devuelto.
  List<Prestamo> get prestamosActivos =>
      _prestamos.where((p) => p.activo).toList();

  /// Préstamos vencidos o por vencer, del más urgente al menos urgente.
  List<Prestamo> get alertas => _prestamos
      .where((p) => p.vencido || p.porVencer)
      .toList()
    ..sort((a, b) => a.fechaMaxima.compareTo(b.fechaMaxima));

  /// Ajusta los ejemplares disponibles según los préstamos activos.
  void _sincronizarInventario() {
    for (final libro in _libros) {
      final prestados =
          _prestamos.where((p) => p.activo && p.libro == libro).length;
      libro.ejemplaresDisponibles =
          (libro.ejemplaresTotal - prestados).clamp(0, libro.ejemplaresTotal);
    }
  }

  // ---- Libros ----

  bool codigoLibroRepetido(String codigo, {Libro? ignorar}) =>
      _libros.any((l) => l != ignorar && l.codigo == codigo.toUpperCase());

  void agregarLibro(Libro libro) {
    _libros.add(libro);
    _guardar((repo) => repo.insertarLibro(libro));
    notifyListeners();
  }

  void actualizarLibro(Libro original, Libro nuevo) {
    final codigoAnterior = original.codigo;
    final portadaAnterior = original.portada;
    original.actualizarDesde(nuevo);
    if (portadaAnterior != null && portadaAnterior != original.portada) {
      servicios.imagen.borrar(portadaAnterior); // la portada vieja ya no sirve
    }
    _guardar((repo) => repo.actualizarLibro(codigoAnterior, original));
    notifyListeners();
  }

  // EXPONER (Fase 5) ----------------------------------------
  // Palabras clave: regla de negocio, prestamo activo, motivo de rechazo.
  // Decir: "Un libro con prestamos sin devolver no se puede eliminar; la pantalla muestra el motivo."
  /// Motivo por el que un libro no se puede eliminar, o null si se puede.
  String? motivoNoEliminarLibro(Libro libro) =>
      _prestamos.any((p) => p.activo && p.libro == libro)
          ? 'No se puede eliminar: tiene préstamos sin devolver'
          : null;

  /// Elimina el libro (y su historial de préstamos ya devueltos, igual que
  /// el ON DELETE CASCADE de la base de datos). Devuelve el mensaje de error
  /// si no se pudo.
  String? eliminarLibro(Libro libro) {
    final motivo = motivoNoEliminarLibro(libro);
    if (motivo != null) return motivo;
    _libros.remove(libro);
    _prestamos.removeWhere((p) => p.libro == libro);
    servicios.imagen.borrar(libro.portada);
    _guardar((repo) => repo.eliminarLibro(libro.codigo));
    notifyListeners();
    return null;
  }

  // ---- Estudiantes ----

  bool codigoEstudianteRepetido(String codigo, {Estudiante? ignorar}) =>
      _estudiantes
          .any((e) => e != ignorar && e.codigo == codigo.toUpperCase());

  void agregarEstudiante(Estudiante estudiante) {
    _estudiantes.add(estudiante);
    _guardar((repo) => repo.insertarEstudiante(estudiante));
    notifyListeners();
  }

  void actualizarEstudiante(Estudiante original, Estudiante nuevo) {
    final codigoAnterior = original.codigo;
    original.codigo = nuevo.codigo;
    original.nombre = nuevo.nombre;
    original.correo = nuevo.correo;
    _guardar((repo) => repo.actualizarEstudiante(codigoAnterior, original));
    notifyListeners();
  }

  /// Motivo por el que un estudiante no se puede eliminar, o null si se puede.
  String? motivoNoEliminarEstudiante(Estudiante estudiante) =>
      _prestamos.any((p) => p.estudiante == estudiante)
          ? 'No se puede eliminar: tiene préstamos registrados'
          : null;

  /// Elimina el estudiante. Devuelve el mensaje de error si no se pudo.
  String? eliminarEstudiante(Estudiante estudiante) {
    final motivo = motivoNoEliminarEstudiante(estudiante);
    if (motivo != null) return motivo;
    _estudiantes.remove(estudiante);
    _guardar((repo) => repo.eliminarEstudiante(estudiante.codigo));
    notifyListeners();
    return null;
  }

  // ---- Préstamos ----

  void registrarPrestamo(
    Libro libro,
    Estudiante estudiante,
    DateTime fechaMaxima, {
    double? latitud,
    double? longitud,
  }) {
    final prestamo = Prestamo(
      libro: libro,
      estudiante: estudiante,
      fechaPrestamo: DateTime.now(),
      fechaMaxima: fechaMaxima,
      latitud: latitud,
      longitud: longitud,
    );
    _prestamos.add(prestamo);
    libro.ejemplaresDisponibles--; // sale un ejemplar
    _guardar((repo) => repo.insertarPrestamo(prestamo));
    notifyListeners();
  }

  void devolver(Prestamo prestamo) {
    prestamo.fechaDevolucion = DateTime.now();
    prestamo.libro.ejemplaresDisponibles++; // el ejemplar vuelve
    _guardar((repo) => repo.actualizarPrestamo(prestamo));
    notifyListeners();
  }

  /// Vuelve a avisar a las pantallas (botón "actualizar"): útil porque
  /// "vencido" y "por vencer" dependen de la fecha de hoy.
  void actualizar() => notifyListeners();
}

/// Entrega el [AppState] a todas las pantallas que están debajo de él.
///
/// Es un InheritedNotifier: las pantallas que usan [EstadoApp.of] se
/// redibujan automáticamente cuando el estado avisa un cambio.
class EstadoApp extends InheritedNotifier<AppState> {
  const EstadoApp({
    super.key,
    required AppState estado,
    required super.child,
  }) : super(notifier: estado);

  /// Para usar dentro de build(): la pantalla se redibuja si hay cambios.
  static AppState of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<EstadoApp>();
    assert(inherited != null, 'Falta EstadoApp sobre este widget');
    return inherited!.notifier!;
  }

  /// Para usar en botones y formularios: lee el estado sin suscribirse.
  static AppState leer(BuildContext context) {
    final inherited =
        context.getInheritedWidgetOfExactType<EstadoApp>();
    assert(inherited != null, 'Falta EstadoApp sobre este widget');
    return inherited!.notifier!;
  }
}
