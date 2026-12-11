import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';
import 'mapeo.dart';
import 'repositorio.dart';

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: se comporta como la base sin SQLite, bandera fallar, probar errores.
// Decir: "Con este repositorio pruebo todo sin depender del teléfono, y la bandera fallar simula errores."
/// Repositorio en memoria para las pruebas: se comporta como la base de datos
/// (códigos únicos, borrado en cascada de los préstamos de un libro, borrado
/// restringido de estudiantes con préstamos) pero sin necesitar SQLite.
class RepositorioMemoria implements Repositorio {
  final List<Map<String, Object?>> _libros = [];
  final List<Map<String, Object?>> _estudiantes = [];
  final List<Map<String, Object?>> _prestamos = [];
  int _siguienteId = 1;

  /// Si es true, toda operación de escritura falla (para probar errores).
  bool fallar = false;

  void _revisar(String queHacia) {
    if (fallar) throw ErrorPersistencia('$queHacia: disco lleno (simulado)');
  }

  int _indice(List<Map<String, Object?>> tabla, String codigo) =>
      tabla.indexWhere((f) => f['codigo'] == codigo);

  int get totalLibros => _libros.length;
  int get totalEstudiantes => _estudiantes.length;
  int get totalPrestamos => _prestamos.length;

  @override
  Future<DatosGuardados> cargar() async => Mapeo.armar(
        _libros.map((f) => Map<String, Object?>.of(f)).toList(),
        _estudiantes.map((f) => Map<String, Object?>.of(f)).toList(),
        _prestamos.map((f) => Map<String, Object?>.of(f)).toList(),
      );

  @override
  Future<void> insertarLibro(Libro libro) async {
    _revisar('No se pudo guardar el libro');
    if (_indice(_libros, libro.codigo) >= 0) {
      throw const ErrorPersistencia(
          'No se pudo guardar el libro: ese código ya existe');
    }
    _libros.add(Mapeo.libroAFila(libro));
  }

  @override
  Future<void> actualizarLibro(String codigoAnterior, Libro libro) async {
    _revisar('No se pudo actualizar el libro');
    final i = _indice(_libros, codigoAnterior);
    if (i < 0) return;
    _libros[i] = Mapeo.libroAFila(libro);
    if (codigoAnterior != libro.codigo) {
      for (final p in _prestamos) {
        if (p['libro_codigo'] == codigoAnterior) {
          p['libro_codigo'] = libro.codigo; // ON UPDATE CASCADE
        }
      }
    }
  }

  @override
  Future<void> eliminarLibro(String codigo) async {
    _revisar('No se pudo eliminar el libro');
    _libros.removeWhere((f) => f['codigo'] == codigo);
    _prestamos.removeWhere((f) => f['libro_codigo'] == codigo); // CASCADE
  }

  @override
  Future<void> insertarEstudiante(Estudiante estudiante) async {
    _revisar('No se pudo guardar el estudiante');
    if (_indice(_estudiantes, estudiante.codigo) >= 0) {
      throw const ErrorPersistencia(
          'No se pudo guardar el estudiante: ese código ya existe');
    }
    _estudiantes.add(Mapeo.estudianteAFila(estudiante));
  }

  @override
  Future<void> actualizarEstudiante(
      String codigoAnterior, Estudiante estudiante) async {
    _revisar('No se pudo actualizar el estudiante');
    final i = _indice(_estudiantes, codigoAnterior);
    if (i < 0) return;
    _estudiantes[i] = Mapeo.estudianteAFila(estudiante);
    if (codigoAnterior != estudiante.codigo) {
      for (final p in _prestamos) {
        if (p['estudiante_codigo'] == codigoAnterior) {
          p['estudiante_codigo'] = estudiante.codigo;
        }
      }
    }
  }

  @override
  Future<void> eliminarEstudiante(String codigo) async {
    _revisar('No se pudo eliminar el estudiante');
    if (_prestamos.any((f) => f['estudiante_codigo'] == codigo)) {
      throw const ErrorPersistencia(
          'No se pudo eliminar el estudiante: tiene préstamos'); // RESTRICT
    }
    _estudiantes.removeWhere((f) => f['codigo'] == codigo);
  }

  @override
  Future<void> insertarPrestamo(Prestamo prestamo) async {
    _revisar('No se pudo guardar el préstamo');
    prestamo.id = _siguienteId++;
    _prestamos.add({'id': prestamo.id, ...Mapeo.prestamoAFila(prestamo)});
  }

  @override
  Future<void> actualizarPrestamo(Prestamo prestamo) async {
    _revisar('No se pudo actualizar el préstamo');
    final i = _prestamos.indexWhere((f) => f['id'] == prestamo.id);
    if (i < 0) return;
    _prestamos[i] = {'id': prestamo.id, ...Mapeo.prestamoAFila(prestamo)};
  }
}
