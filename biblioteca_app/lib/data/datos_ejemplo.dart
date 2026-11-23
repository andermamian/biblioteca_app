import '../models/estudiante.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';

/// Datos de ejemplo con los que arranca la aplicación.
///
/// Con SQLite estos datos se insertan una sola vez, al crear la base de datos
/// (o al actualizarla de versión). Sin base de datos ([AppState] en memoria,
/// como en las pruebas) se usan directamente. Las coordenadas son de ejemplo
/// (zona de Puerto Santander, Norte de Santander).
class DatosEjemplo {
  DatosEjemplo._();

  static List<Libro> libros() => [
        Libro(
          codigo: 'LIB-001',
          titulo: 'Cien años de soledad',
          autor: 'Gabriel García Márquez',
          categoria: 'Literatura',
          ejemplaresTotal: 3,
        ),
        Libro(
          codigo: 'LIB-002',
          titulo: 'Clean Code',
          autor: 'Robert C. Martin',
          categoria: 'Tecnología',
          ejemplaresTotal: 2,
        ),
        Libro(
          codigo: 'LIB-003',
          titulo: 'El Principito',
          autor: 'Antoine de Saint-Exupéry',
          categoria: 'Infantil',
          ejemplaresTotal: 1,
        ),
        Libro(
          codigo: 'LIB-004',
          titulo: 'Don Quijote de la Mancha',
          autor: 'Miguel de Cervantes',
          categoria: 'Literatura',
          ejemplaresTotal: 2,
        ),
        Libro(
          codigo: 'LIB-005',
          titulo: 'Programming Flutter',
          autor: 'Carmine Zaccagnino',
          categoria: 'Tecnología',
          ejemplaresTotal: 2,
        ),
        Libro(
          codigo: 'LIB-006',
          titulo: 'Cartilla de Ciencias Naturales',
          autor: 'Editorial Escolar',
          categoria: 'Ciencias',
          ejemplaresTotal: 4,
        ),
        Libro(
          codigo: 'LIB-007',
          titulo: 'Matemáticas Divertidas',
          autor: 'Equipo Pedagógico',
          categoria: 'Matemáticas',
          ejemplaresTotal: 3,
        ),
        Libro(
          codigo: 'LIB-008',
          titulo: 'Rayuela',
          autor: 'Julio Cortázar',
          categoria: 'Literatura',
          ejemplaresTotal: 1,
        ),
      ];

  static List<Estudiante> estudiantes() => [
        Estudiante(
          codigo: 'EST-001',
          nombre: 'Ana Torres',
          correo: 'ana.torres@correo.com',
        ),
        Estudiante(
          codigo: 'EST-002',
          nombre: 'Luis Ramírez',
          correo: 'luis.ramirez@correo.com',
        ),
        Estudiante(
          codigo: 'EST-003',
          nombre: 'María Fernanda Peña',
          correo: 'maria.pena@correo.com',
        ),
        Estudiante(
          codigo: 'EST-004',
          nombre: 'Carlos Pérez',
          correo: 'carlos.perez@correo.com',
        ),
        Estudiante(
          codigo: 'EST-005',
          nombre: 'Laura Gómez',
          correo: 'laura.gomez@correo.com',
        ),
        Estudiante(
          codigo: 'EST-006',
          nombre: 'Sofía Rojas',
          correo: 'sofia.rojas@correo.com',
        ),
      ];

  /// Las fechas se calculan a partir de hoy para que siempre haya un
  /// préstamo vencido, uno por vencer y uno ya devuelto.
  static List<Prestamo> prestamos(
    List<Libro> libros,
    List<Estudiante> estudiantes,
  ) {
    final hoy = DateTime.now();
    DateTime dia(int desdeHoy) => hoy.add(Duration(days: desdeHoy));

    return [
      // El Principito está prestado a Luis y vence en 2 días.
      Prestamo(
        id: 1,
        libro: libros[2],
        estudiante: estudiantes[1],
        fechaPrestamo: dia(-5),
        fechaMaxima: dia(2),
        latitud: 8.36670,
        longitud: -72.41670,
      ),
      // Clean Code está vencido hace 3 días (1 de sus 2 ejemplares).
      Prestamo(
        id: 2,
        libro: libros[1],
        estudiante: estudiantes[0],
        fechaPrestamo: dia(-10),
        fechaMaxima: dia(-3),
      ),
      // Préstamo ya devuelto: solo aparece en el historial.
      Prestamo(
        id: 3,
        libro: libros[0],
        estudiante: estudiantes[1],
        fechaPrestamo: dia(-22),
        fechaMaxima: dia(-15),
        fechaDevolucion: dia(-16),
      ),
      // Don Quijote: 1 de 2 ejemplares prestado, vence en 3 días.
      Prestamo(
        id: 4,
        libro: libros[3],
        estudiante: estudiantes[3],
        fechaPrestamo: dia(-4),
        fechaMaxima: dia(3),
        latitud: 8.36712,
        longitud: -72.41655,
      ),
      // Programming Flutter: vencido hace 1 día.
      Prestamo(
        id: 5,
        libro: libros[4],
        estudiante: estudiantes[4],
        fechaPrestamo: dia(-9),
        fechaMaxima: dia(-1),
        latitud: 8.36655,
        longitud: -72.41702,
      ),
      // Cartilla de Ciencias: vence hoy.
      Prestamo(
        id: 6,
        libro: libros[5],
        estudiante: estudiantes[5],
        fechaPrestamo: dia(-7),
        fechaMaxima: dia(0),
      ),
      // Dos préstamos ya devueltos para el historial.
      Prestamo(
        id: 7,
        libro: libros[6],
        estudiante: estudiantes[3],
        fechaPrestamo: dia(-30),
        fechaMaxima: dia(-23),
        fechaDevolucion: dia(-25),
      ),
      Prestamo(
        id: 8,
        libro: libros[4],
        estudiante: estudiantes[5],
        fechaPrestamo: dia(-40),
        fechaMaxima: dia(-33),
        fechaDevolucion: dia(-35),
        latitud: 8.36690,
        longitud: -72.41680,
      ),
    ];
  }
}
