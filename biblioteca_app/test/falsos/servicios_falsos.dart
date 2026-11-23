import 'package:biblioteca_app/servicios/servicios.dart';

/// Cámara/galería falsa: devuelve una ruta fija o lanza el error indicado.
class ImagenFalsa implements ServicioImagen {
  String? ruta = '/falsa/portada.jpg';
  ErrorServicio? error;
  final List<String?> borradas = [];
  int llamadasCamara = 0;
  int llamadasGaleria = 0;

  /// Por defecto hay cámara (como en un teléfono); en una prueba se pone false.
  @override
  bool camaraDisponible = true;

  @override
  Future<String?> tomarFoto() async {
    llamadasCamara++;
    if (error != null) throw error!;
    return ruta;
  }

  @override
  Future<String?> elegirDeGaleria() async {
    llamadasGaleria++;
    if (error != null) throw error!;
    return ruta;
  }

  @override
  Future<void> borrar(String? rutaImagen) async => borradas.add(rutaImagen);
}

/// GPS falso: devuelve una posición fija o lanza el error indicado.
class UbicacionFalsa implements ServicioUbicacion {
  Ubicacion posicion = const Ubicacion(4.60971, -74.08175);
  ErrorServicio? error;
  final List<AccionAjustes> ajustesAbiertos = [];

  @override
  Future<Ubicacion> obtener() async {
    if (error != null) throw error!;
    return posicion;
  }

  @override
  Future<void> abrirAjustes(AccionAjustes accion) async =>
      ajustesAbiertos.add(accion);
}

Servicios serviciosFalsos([ImagenFalsa? imagen, UbicacionFalsa? ubicacion]) =>
    Servicios(
      imagen: imagen ?? ImagenFalsa(),
      ubicacion: ubicacion ?? UbicacionFalsa(),
    );
