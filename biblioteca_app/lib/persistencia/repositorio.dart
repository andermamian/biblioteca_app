import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';

/// Todo lo que hay guardado, ya convertido a objetos.
class DatosGuardados {
  final List<Libro> libros;
  final List<Estudiante> estudiantes;
  final List<Prestamo> prestamos;

  const DatosGuardados({
    required this.libros,
    required this.estudiantes,
    required this.prestamos,
  });
}

/// Error al leer o escribir en la base de datos, con un mensaje que se le
/// puede mostrar al usuario.
class ErrorPersistencia implements Exception {
  final String mensaje;
  const ErrorPersistencia(this.mensaje);

  @override
  String toString() => 'ErrorPersistencia: $mensaje';
}

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: patron repositorio, clase abstracta, CRUD, AppState solo conoce el contrato.
// Decir: "AppState no sabe si debajo hay SQLite o una lista en memoria; solo conoce este contrato."
/// Contrato de almacenamiento (CRUD de las tres entidades).
///
/// [AppState] solo conoce esta clase abstracta. La implementación real usa
/// SQLite ([RepositorioSqlite]); las pruebas usan [RepositorioMemoria].
abstract class Repositorio {
  /// Lee todo (Read).
  Future<DatosGuardados> cargar();

  // Libros: Create, Update, Delete.
  Future<void> insertarLibro(Libro libro);
  Future<void> actualizarLibro(String codigoAnterior, Libro libro);
  Future<void> eliminarLibro(String codigo);

  // Estudiantes.
  Future<void> insertarEstudiante(Estudiante estudiante);
  Future<void> actualizarEstudiante(
      String codigoAnterior, Estudiante estudiante);
  Future<void> eliminarEstudiante(String codigo);

  // Préstamos: al insertar se asigna [Prestamo.id].
  Future<void> insertarPrestamo(Prestamo prestamo);
  Future<void> actualizarPrestamo(Prestamo prestamo);
}
