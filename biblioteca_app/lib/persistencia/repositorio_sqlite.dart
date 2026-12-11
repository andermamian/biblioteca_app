import 'package:path/path.dart' as ruta;
import 'package:sqflite/sqflite.dart';

import '../data/datos_ejemplo.dart';
import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';
import 'mapeo.dart';
import 'repositorio.dart';

/// Repositorio real: guarda todo en un archivo SQLite (`biblioteca.db`) dentro
/// de la carpeta privada de la aplicación, con el paquete sqflite.
class RepositorioSqlite implements Repositorio {
  // Nombre propio de esta app: otro proyecto en el mismo teléfono o emulador
  // (por ejemplo una versión anterior) podría haber creado `biblioteca.db` con
  // otras tablas.
  static const _nombreArchivo = 'biblioteca_escolar.db';
  // EXPONER (Fase 5) ----------------------------------------
  // Palabras clave: version de la base, onUpgrade, agrega datos sin repetir ni pisar lo existente.
  // Decir: "La base tiene version 2; al actualizar, onUpgrade agrega datos de ejemplo sin borrar lo del usuario."
  static const _version = 2;

  final Database _db;
  RepositorioSqlite._(this._db);

  /// Abre (o crea) la base de datos. La primera vez crea las tablas y las
  /// llena con los datos de ejemplo. Si el archivo existe pero tiene tablas
  /// de otra versión de la app (sin las columnas esperadas), se borra y se
  /// vuelve a crear.
  static Future<RepositorioSqlite> abrir({String? rutaArchivo}) async {
    try {
      final destino = rutaArchivo ??
          ruta.join(await getDatabasesPath(), _nombreArchivo);
      var db = await _abrirArchivo(destino);
      if (!await _esquemaValido(db)) {
        await db.close();
        await deleteDatabase(destino);
        db = await _abrirArchivo(destino);
      }
      return RepositorioSqlite._(db);
    } on DatabaseException catch (e) {
      throw ErrorPersistencia('No se pudo abrir la base de datos: $e');
    }
  }

  static Future<Database> _abrirArchivo(String destino) => openDatabase(
        destino,
        version: _version,
        // SQLite no aplica las claves foráneas si no se activan.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await crearTablas(db);
          await _sembrar(db);
        },
        // Versión 2: más datos de ejemplo. INSERT OR IGNORE no repite ni
        // pisa lo que ya existe en la base.
        onUpgrade: (db, anterior, nueva) async {
          if (anterior < 2) await _sembrar(db);
        },
      );

  /// Comprueba que las tres tablas tengan las columnas que usa la app.
  static Future<bool> _esquemaValido(Database db) async {
    const esperadas = {
      'libros': ['codigo', 'titulo', 'autor', 'categoria', 'ejemplares_total', 'portada'],
      'estudiantes': ['codigo', 'nombre', 'correo'],
      'prestamos': [
        'id', 'libro_codigo', 'estudiante_codigo', 'fecha_prestamo',
        'fecha_maxima', 'fecha_devolucion', 'latitud', 'longitud',
      ],
    };
    for (final entrada in esperadas.entries) {
      final filas = await db.rawQuery('PRAGMA table_info(${entrada.key})');
      final columnas = filas.map((f) => f['name']).toSet();
      if (!columnas.containsAll(entrada.value)) return false;
    }
    return true;
  }

  // EXPONER (Fase 5) ----------------------------------------
  // Palabras clave: tres tablas, clave primaria, clave foranea, ON DELETE CASCADE en libros, RESTRICT en estudiantes, CHECK.
  // Decir: "El codigo es clave primaria, no se repite. Si borro un libro se borran sus prestamos;
  // un estudiante con prestamos no se puede borrar."
  /// Sentencias CREATE TABLE (públicas para poder revisarlas y probarlas).
  static const sentenciasCrear = [
    '''
    CREATE TABLE libros (
      codigo TEXT PRIMARY KEY,
      titulo TEXT NOT NULL,
      autor TEXT NOT NULL,
      categoria TEXT NOT NULL,
      ejemplares_total INTEGER NOT NULL CHECK (ejemplares_total >= 1),
      portada TEXT
    )
    ''',
    '''
    CREATE TABLE estudiantes (
      codigo TEXT PRIMARY KEY,
      nombre TEXT NOT NULL,
      correo TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE prestamos (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      libro_codigo TEXT NOT NULL
        REFERENCES libros(codigo) ON UPDATE CASCADE ON DELETE CASCADE,
      estudiante_codigo TEXT NOT NULL
        REFERENCES estudiantes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT,
      fecha_prestamo TEXT NOT NULL,
      fecha_maxima TEXT NOT NULL,
      fecha_devolucion TEXT,
      latitud REAL,
      longitud REAL
    )
    ''',
  ];

  static Future<void> crearTablas(DatabaseExecutor db) async {
    for (final sql in sentenciasCrear) {
      await db.execute(sql);
    }
  }

  static Future<void> _sembrar(DatabaseExecutor db) async {
    final libros = DatosEjemplo.libros();
    final estudiantes = DatosEjemplo.estudiantes();
    final prestamos = DatosEjemplo.prestamos(libros, estudiantes);
    const ignorar = ConflictAlgorithm.ignore;
    for (final l in libros) {
      await db.insert('libros', Mapeo.libroAFila(l), conflictAlgorithm: ignorar);
    }
    for (final e in estudiantes) {
      await db.insert('estudiantes', Mapeo.estudianteAFila(e),
          conflictAlgorithm: ignorar);
    }
    for (final p in prestamos) {
      // Id fijo: así un préstamo de ejemplo nunca se duplica.
      await db.insert('prestamos', {'id': p.id, ...Mapeo.prestamoAFila(p)},
          conflictAlgorithm: ignorar);
    }
  }

  // EXPONER (Fase 5) ----------------------------------------
  // Palabras clave: convierte el error de SQLite, ErrorPersistencia, mensaje entendible, codigo repetido.
  // Decir: "Si SQLite falla, se convierte en un ErrorPersistencia con un mensaje que el usuario entiende."
  /// Ejecuta [accion] y convierte los errores de SQLite en [ErrorPersistencia]
  /// con un texto entendible.
  Future<T> _proteger<T>(Future<T> Function() accion, String queHacia) async {
    try {
      return await accion();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw ErrorPersistencia('$queHacia: ese código ya existe');
      }
      throw ErrorPersistencia('$queHacia: $e');
    }
  }

  @override
  Future<DatosGuardados> cargar() => _proteger(() async {
        final libros = await _db.query('libros', orderBy: 'titulo');
        final estudiantes = await _db.query('estudiantes', orderBy: 'nombre');
        final prestamos = await _db.query('prestamos', orderBy: 'id');
        return Mapeo.armar(libros, estudiantes, prestamos);
      }, 'No se pudieron leer los datos');

  @override
  Future<void> insertarLibro(Libro libro) => _proteger(
        () => _db.insert('libros', Mapeo.libroAFila(libro)),
        'No se pudo guardar el libro',
      );

  @override
  Future<void> actualizarLibro(String codigoAnterior, Libro libro) =>
      _proteger(
        () => _db.update(
          'libros',
          Mapeo.libroAFila(libro),
          where: 'codigo = ?',
          whereArgs: [codigoAnterior],
        ),
        'No se pudo actualizar el libro',
      );

  @override
  Future<void> eliminarLibro(String codigo) => _proteger(
        () => _db.delete('libros', where: 'codigo = ?', whereArgs: [codigo]),
        'No se pudo eliminar el libro',
      );

  @override
  Future<void> insertarEstudiante(Estudiante estudiante) => _proteger(
        () => _db.insert('estudiantes', Mapeo.estudianteAFila(estudiante)),
        'No se pudo guardar el estudiante',
      );

  @override
  Future<void> actualizarEstudiante(
          String codigoAnterior, Estudiante estudiante) =>
      _proteger(
        () => _db.update(
          'estudiantes',
          Mapeo.estudianteAFila(estudiante),
          where: 'codigo = ?',
          whereArgs: [codigoAnterior],
        ),
        'No se pudo actualizar el estudiante',
      );

  @override
  Future<void> eliminarEstudiante(String codigo) => _proteger(
        () =>
            _db.delete('estudiantes', where: 'codigo = ?', whereArgs: [codigo]),
        'No se pudo eliminar el estudiante',
      );

  @override
  Future<void> insertarPrestamo(Prestamo prestamo) => _proteger(() async {
        prestamo.id = await _db.insert('prestamos', Mapeo.prestamoAFila(prestamo));
      }, 'No se pudo guardar el préstamo');

  @override
  Future<void> actualizarPrestamo(Prestamo prestamo) => _proteger(
        () => _db.update(
          'prestamos',
          Mapeo.prestamoAFila(prestamo),
          where: 'id = ?',
          whereArgs: [prestamo.id],
        ),
        'No se pudo actualizar el préstamo',
      );

  Future<void> cerrar() => _db.close();
}
