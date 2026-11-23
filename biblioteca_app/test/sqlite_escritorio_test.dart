// Prueba de SQLite REAL en el computador (Linux Mint, Windows o macOS).
// Usa sqflite_common_ffi y un archivo temporal; necesita la biblioteca del
// sistema libsqlite3 (en Mint: sudo apt install libsqlite3-dev).
import 'dart:io';

import 'package:biblioteca_app/models/estudiante.dart';
import 'package:biblioteca_app/models/libro.dart';
import 'package:biblioteca_app/persistencia/repositorio.dart';
import 'package:biblioteca_app/persistencia/repositorio_sqlite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory carpeta;
  late String archivo;

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('biblioteca_test_');
    archivo = '${carpeta.path}/prueba.db';
  });

  tearDown(() => carpeta.deleteSync(recursive: true));

  Libro libroNuevo() => Libro(
        codigo: 'LIB-900',
        titulo: 'Rayuela',
        autor: 'Julio Cortázar',
        categoria: 'Literatura',
        ejemplaresTotal: 2,
      );

  test('la base nueva se crea con los datos de ejemplo', () async {
    final repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    final datos = await repo.cargar();
    expect(datos.libros.length, 8);
    expect(datos.estudiantes.length, 6);
    expect(datos.prestamos.length, 8);
    await repo.cerrar();
  });

  test('CRUD de libros: crear, leer, actualizar y eliminar en SQLite real',
      () async {
    final repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);

    await repo.insertarLibro(libroNuevo());
    var datos = await repo.cargar();
    expect(datos.libros.any((l) => l.codigo == 'LIB-900'), isTrue);

    await repo.actualizarLibro(
        'LIB-900',
        Libro(
          codigo: 'LIB-900',
          titulo: 'Rayuela (edición 2)',
          autor: 'Julio Cortázar',
          categoria: 'Literatura',
          ejemplaresTotal: 3,
        ));
    datos = await repo.cargar();
    expect(
        datos.libros.firstWhere((l) => l.codigo == 'LIB-900').titulo,
        'Rayuela (edición 2)');

    await repo.eliminarLibro('LIB-900');
    datos = await repo.cargar();
    expect(datos.libros.any((l) => l.codigo == 'LIB-900'), isFalse);
    await repo.cerrar();
  });

  test('los datos siguen ahí al cerrar y volver a abrir el archivo', () async {
    var repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    await repo.insertarLibro(libroNuevo());
    await repo.cerrar();

    repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    final datos = await repo.cargar();
    expect(datos.libros.any((l) => l.codigo == 'LIB-900'), isTrue);
    expect(datos.libros.length, 9); // 8 de ejemplo + 1 nuevo, sin duplicar
    await repo.cerrar();
  });

  test('un código repetido se informa como ErrorPersistencia', () async {
    final repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    await repo.insertarLibro(libroNuevo());
    await expectLater(() => repo.insertarLibro(libroNuevo()),
        throwsA(isA<ErrorPersistencia>()));
    await repo.cerrar();
  });

  test('un estudiante con préstamos no se puede eliminar (RESTRICT)', () async {
    final repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    final datos = await repo.cargar();
    final conPrestamo = datos.prestamos.first.estudiante.codigo;
    await expectLater(() => repo.eliminarEstudiante(conPrestamo),
        throwsA(isA<ErrorPersistencia>()));
    await repo.cerrar();
  });

  test('insertar un estudiante nuevo y leerlo', () async {
    final repo = await RepositorioSqlite.abrir(rutaArchivo: archivo);
    await repo.insertarEstudiante(Estudiante(
        codigo: 'EST-900', nombre: 'Ana Prueba', correo: 'ana@correo.com'));
    final datos = await repo.cargar();
    expect(datos.estudiantes.any((e) => e.codigo == 'EST-900'), isTrue);
    await repo.cerrar();
  });
}
