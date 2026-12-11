import 'package:biblioteca_app/models/estudiante.dart';
import 'package:biblioteca_app/models/libro.dart';
import 'package:biblioteca_app/persistencia/mapeo.dart';
import 'package:biblioteca_app/persistencia/repositorio_memoria.dart';
import 'package:biblioteca_app/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos/servicios_falsos.dart';

/// Crea un AppState conectado al repositorio y carga lo que haya guardado.
Future<AppState> abrir(RepositorioMemoria repo, [ImagenFalsa? imagen]) async {
  final estado =
      AppState(repositorio: repo, servicios: serviciosFalsos(imagen));
  await estado.iniciar();
  return estado;
}

Libro libroNuevo({String codigo = 'LIB-100', String? portada}) => Libro(
      codigo: codigo,
      titulo: 'Rayuela',
      autor: 'Julio Cortázar',
      categoria: 'Literatura',
      ejemplaresTotal: 2,
      portada: portada,
    );

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: pruebas de persistencia, CRUD completo, sobrevive a reabrir la app, errores sin romper la cola.
// Decir: "Estas pruebas verifican que lo guardado sigue ahi al reabrir y que un error no tumba la app."
void main() {
  group('CRUD completo de libros con persistencia', () {
    test('Create: el libro nuevo queda guardado y sobrevive a reabrir la app',
        () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      expect(estado.libros, isEmpty); // base vacía al comienzo

      estado.agregarLibro(libroNuevo());
      await estado.esperarGuardado();
      expect(repo.totalLibros, 1);

      // "Cerrar y abrir la app": un AppState nuevo sobre la misma base.
      final reabierto = await abrir(repo);
      expect(reabierto.libros.single.titulo, 'Rayuela');
      expect(reabierto.libros.single.ejemplaresDisponibles, 2);
    });

    test('Read: los datos de ejemplo no se mezclan cuando hay base de datos',
        () async {
      final estado = await abrir(RepositorioMemoria());
      expect(estado.libros, isEmpty);
      expect(estado.estudiantes, isEmpty);
      expect(estado.prestamos, isEmpty);
    });

    test('Update: los cambios (incluida la portada) se guardan', () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarLibro(libroNuevo());
      final libro = estado.libros.single;

      estado.actualizarLibro(
        libro,
        Libro(
          codigo: 'LIB-100',
          titulo: 'Rayuela (edición 2)',
          autor: 'Julio Cortázar',
          categoria: 'Novela',
          ejemplaresTotal: 5,
          portada: '/falsa/nueva.jpg',
        ),
      );
      await estado.esperarGuardado();

      final reabierto = await abrir(repo);
      final guardado = reabierto.libros.single;
      expect(guardado.titulo, 'Rayuela (edición 2)');
      expect(guardado.ejemplaresTotal, 5);
      expect(guardado.portada, '/falsa/nueva.jpg');
    });

    test('Update: cambiar el código conserva los préstamos del libro',
        () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarLibro(libroNuevo());
      estado.agregarEstudiante(
          Estudiante(codigo: 'E-1', nombre: 'Ana', correo: 'a@b.co'));
      estado.registrarPrestamo(estado.libros.single, estado.estudiantes.single,
          DateTime.now().add(const Duration(days: 5)));

      estado.actualizarLibro(estado.libros.single, libroNuevo(codigo: 'LIB-200'));
      await estado.esperarGuardado();

      final reabierto = await abrir(repo);
      expect(reabierto.prestamos.single.libro.codigo, 'LIB-200');
    });

    test('Delete: el libro desaparece de la base y se borra su portada',
        () async {
      final repo = RepositorioMemoria();
      final imagen = ImagenFalsa();
      final estado = await abrir(repo, imagen);
      estado.agregarLibro(libroNuevo(portada: '/falsa/p.jpg'));

      expect(estado.eliminarLibro(estado.libros.single), isNull);
      await estado.esperarGuardado();

      expect(repo.totalLibros, 0);
      expect(imagen.borradas, contains('/falsa/p.jpg'));
    });

    test('Delete: no se elimina un libro con un préstamo sin devolver',
        () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarLibro(libroNuevo());
      estado.agregarEstudiante(
          Estudiante(codigo: 'E-1', nombre: 'Ana', correo: 'a@b.co'));
      estado.registrarPrestamo(estado.libros.single, estado.estudiantes.single,
          DateTime.now().add(const Duration(days: 5)));

      expect(estado.eliminarLibro(estado.libros.single), isNotNull);
      await estado.esperarGuardado();
      expect(repo.totalLibros, 1);
    });
  });

  group('Estudiantes y préstamos', () {
    test('un préstamo y su devolución se guardan', () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarLibro(libroNuevo());
      estado.agregarEstudiante(
          Estudiante(codigo: 'E-1', nombre: 'Ana', correo: 'a@b.co'));
      estado.registrarPrestamo(
        estado.libros.single,
        estado.estudiantes.single,
        DateTime.now().add(const Duration(days: 5)),
        latitud: 4.6,
        longitud: -74.08,
      );
      await estado.esperarGuardado();

      var reabierto = await abrir(repo);
      expect(reabierto.prestamosActivos.length, 1);
      expect(reabierto.prestamos.single.latitud, 4.6);
      expect(reabierto.libros.single.ejemplaresDisponibles, 1);

      estado.devolver(estado.prestamos.single);
      await estado.esperarGuardado();

      reabierto = await abrir(repo);
      expect(reabierto.prestamosActivos, isEmpty);
      expect(reabierto.libros.single.ejemplaresDisponibles, 2);
    });

    test('estudiante: crear, editar y eliminar', () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarEstudiante(
          Estudiante(codigo: 'E-1', nombre: 'Ana', correo: 'a@b.co'));
      estado.actualizarEstudiante(estado.estudiantes.single,
          Estudiante(codigo: 'E-1', nombre: 'Ana Torres', correo: 'a@b.co'));
      await estado.esperarGuardado();
      expect((await abrir(repo)).estudiantes.single.nombre, 'Ana Torres');

      expect(estado.eliminarEstudiante(estado.estudiantes.single), isNull);
      await estado.esperarGuardado();
      expect(repo.totalEstudiantes, 0);
    });
  });

  group('Manejo de errores', () {
    test('si la base falla, la app no se cae y guarda el mensaje', () async {
      final repo = RepositorioMemoria()..fallar = true;
      final estado = await abrir(repo);

      estado.agregarLibro(libroNuevo());
      await estado.esperarGuardado();

      expect(estado.libros.length, 1); // la pantalla sigue funcionando
      expect(estado.errorPersistencia, contains('disco lleno'));
      estado.limpiarError();
      expect(estado.errorPersistencia, isNull);
    });

    test('un código repetido en la base se informa sin romper la cola',
        () async {
      final repo = RepositorioMemoria();
      final estado = await abrir(repo);
      estado.agregarLibro(libroNuevo());
      estado.agregarLibro(libroNuevo()); // mismo código
      estado.agregarLibro(libroNuevo(codigo: 'LIB-101'));
      await estado.esperarGuardado();

      expect(estado.errorPersistencia, contains('ya existe'));
      expect(repo.totalLibros, 2); // la tercera escritura sí se hizo
    });
  });

  group('Mapeo fila <-> objeto', () {
    test('un libro ida y vuelta conserva sus datos', () {
      final fila = Mapeo.libroAFila(libroNuevo(portada: '/p.jpg'));
      final libro = Mapeo.libroDeFila(fila);
      expect(libro.codigo, 'LIB-100');
      expect(libro.ejemplaresTotal, 2);
      expect(libro.portada, '/p.jpg');
    });

    test('las filas de préstamo sin libro o estudiante se ignoran', () {
      final datos = Mapeo.armar(
        [],
        [],
        [
          {
            'id': 1,
            'libro_codigo': 'X',
            'estudiante_codigo': 'Y',
            'fecha_prestamo': DateTime.now().toIso8601String(),
            'fecha_maxima': DateTime.now().toIso8601String(),
            'fecha_devolucion': null,
            'latitud': null,
            'longitud': null,
          }
        ],
      );
      expect(datos.prestamos, isEmpty);
    });
  });
}
