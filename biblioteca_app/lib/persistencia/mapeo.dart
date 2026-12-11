import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';
import 'repositorio.dart';

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: mapeo, objeto a fila, fila a objeto, fechas en texto ISO 8601, ejemplares disponibles se calculan.
// Decir: "SQLite no tiene tipo fecha, por eso se guardan como texto; los ejemplares disponibles se calculan con los prestamos activos."
/// Convierte objetos a filas (Map) y filas a objetos.
///
/// Las fechas se guardan como texto ISO 8601, que SQLite no tiene tipo propio
/// para fechas. Los ejemplares disponibles NO se guardan: se calculan a partir
/// de los préstamos activos.
class Mapeo {
  Mapeo._();

  static Map<String, Object?> libroAFila(Libro l) => {
        'codigo': l.codigo,
        'titulo': l.titulo,
        'autor': l.autor,
        'categoria': l.categoria,
        'ejemplares_total': l.ejemplaresTotal,
        'portada': l.portada,
      };

  static Libro libroDeFila(Map<String, Object?> f) => Libro(
        codigo: f['codigo'] as String,
        titulo: f['titulo'] as String,
        autor: f['autor'] as String,
        categoria: f['categoria'] as String,
        ejemplaresTotal: f['ejemplares_total'] as int,
        portada: f['portada'] as String?,
      );

  static Map<String, Object?> estudianteAFila(Estudiante e) => {
        'codigo': e.codigo,
        'nombre': e.nombre,
        'correo': e.correo,
      };

  static Estudiante estudianteDeFila(Map<String, Object?> f) => Estudiante(
        codigo: f['codigo'] as String,
        nombre: f['nombre'] as String,
        correo: f['correo'] as String,
      );

  /// La fila de un préstamo no incluye el `id` (lo asigna la base de datos).
  static Map<String, Object?> prestamoAFila(Prestamo p) => {
        'libro_codigo': p.libro.codigo,
        'estudiante_codigo': p.estudiante.codigo,
        'fecha_prestamo': p.fechaPrestamo.toIso8601String(),
        'fecha_maxima': p.fechaMaxima.toIso8601String(),
        'fecha_devolucion': p.fechaDevolucion?.toIso8601String(),
        'latitud': p.latitud,
        'longitud': p.longitud,
      };

  /// Arma los préstamos buscando su libro y su estudiante por código.
  /// Las filas huérfanas (sin libro o estudiante) se ignoran.
  static DatosGuardados armar(
    List<Map<String, Object?>> filasLibros,
    List<Map<String, Object?>> filasEstudiantes,
    List<Map<String, Object?>> filasPrestamos,
  ) {
    final libros = filasLibros.map(libroDeFila).toList();
    final estudiantes = filasEstudiantes.map(estudianteDeFila).toList();
    final libroPorCodigo = {for (final l in libros) l.codigo: l};
    final estudiantePorCodigo = {for (final e in estudiantes) e.codigo: e};

    final prestamos = <Prestamo>[];
    for (final f in filasPrestamos) {
      final libro = libroPorCodigo[f['libro_codigo']];
      final estudiante = estudiantePorCodigo[f['estudiante_codigo']];
      if (libro == null || estudiante == null) continue;
      final devolucion = f['fecha_devolucion'] as String?;
      prestamos.add(Prestamo(
        id: f['id'] as int?,
        libro: libro,
        estudiante: estudiante,
        fechaPrestamo: DateTime.parse(f['fecha_prestamo'] as String),
        fechaMaxima: DateTime.parse(f['fecha_maxima'] as String),
        fechaDevolucion: devolucion == null ? null : DateTime.parse(devolucion),
        latitud: (f['latitud'] as num?)?.toDouble(),
        longitud: (f['longitud'] as num?)?.toDouble(),
      ));
    }
    return DatosGuardados(
      libros: libros,
      estudiantes: estudiantes,
      prestamos: prestamos,
    );
  }
}
