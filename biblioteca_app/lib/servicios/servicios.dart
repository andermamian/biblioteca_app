import 'servicio_imagen.dart';
import 'servicio_ubicacion.dart';

export 'servicio_imagen.dart';
export 'servicio_ubicacion.dart';

/// Qué ajustes del teléfono conviene abrir cuando falla un permiso.
enum AccionAjustes { ninguna, ajustesUbicacion, ajustesAplicacion }

/// Error de un servicio del dispositivo (cámara, galería o GPS) con un
/// mensaje para el usuario y, si aplica, la pantalla de ajustes que lo arregla.
class ErrorServicio implements Exception {
  final String mensaje;
  final AccionAjustes accion;
  const ErrorServicio(this.mensaje, {this.accion = AccionAjustes.ninguna});

  @override
  String toString() => 'ErrorServicio: $mensaje';
}

/// Agrupa los servicios del dispositivo. Las pantallas los piden por aquí,
/// y las pruebas los reemplazan por versiones falsas.
class Servicios {
  final ServicioImagen imagen;
  final ServicioUbicacion ubicacion;

  const Servicios({required this.imagen, required this.ubicacion});

  /// Abre la pantalla de ajustes del teléfono que corresponda.
  Future<void> abrirAjustes(AccionAjustes accion) =>
      ubicacion.abrirAjustes(accion);

  factory Servicios.reales() => Servicios(
        imagen: ServicioImagenReal(),
        ubicacion: ServicioUbicacionReal(),
      );
}
