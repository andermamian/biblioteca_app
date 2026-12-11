import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as ruta;
import 'package:path_provider/path_provider.dart';

import 'servicios.dart';

/// Servicio del dispositivo n.º 1: cámara y galería (portadas de libros).
abstract class ServicioImagen {
  /// Si el equipo tiene cámara que la app pueda usar. En Linux, Windows y
  /// macOS image_picker solo ofrece la galería (selector de archivos).
  bool get camaraDisponible;

  /// Abre la cámara. Devuelve la ruta de la imagen guardada, o null si el
  /// usuario canceló.
  Future<String?> tomarFoto();

  /// Abre la galería. Devuelve la ruta de la imagen guardada, o null si el
  /// usuario canceló.
  Future<String?> elegirDeGaleria();

  /// Borra el archivo de una portada que ya no se usa (no falla si no existe).
  Future<void> borrar(String? rutaImagen);
}

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: image_picker, reduce tamaño 1024 y calidad 80, copia a carpeta privada, permiso negado, abrir ajustes.
// Decir: "La imagen del selector es temporal, por eso la copio a la carpeta privada de la app.
// Si el usuario niega el permiso, el servicio lo traduce a un mensaje y ofrece abrir los ajustes."
class ServicioImagenReal implements ServicioImagen {
  final ImagePicker _picker = ImagePicker();

  @override
  bool get camaraDisponible => Platform.isAndroid || Platform.isIOS;

  @override
  Future<String?> tomarFoto() async {
    if (!camaraDisponible) {
      throw const ErrorServicio(
          'La cámara no está disponible en este equipo. Usa la galería.');
    }
    return _obtener(ImageSource.camera);
  }

  @override
  Future<String?> elegirDeGaleria() => _obtener(ImageSource.gallery);

  Future<String?> _obtener(ImageSource fuente) async {
    try {
      // Se reduce el tamaño para que las portadas ocupen poco espacio.
      final archivo = await _picker.pickImage(
        source: fuente,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (archivo == null) return null; // el usuario canceló

      // El archivo del selector es temporal: se copia a la carpeta privada
      // de la app para que siga existiendo al cerrarla (en Linux queda en
      // ~/.local/share/<id de la app>/portadas).
      final base = await getApplicationSupportDirectory();
      final carpeta = Directory(ruta.join(base.path, 'portadas'));
      await carpeta.create(recursive: true);
      var extension = ruta.extension(archivo.path);
      if (extension.isEmpty) extension = '.jpg';
      final destino = ruta.join(
        carpeta.path,
        'portada_${DateTime.now().millisecondsSinceEpoch}$extension',
      );
      await File(archivo.path).copy(destino);
      return destino;
    } on PlatformException catch (e) {
      // image_picker avisa con estos códigos cuando el usuario negó el permiso.
      if (e.code == 'camera_access_denied' ||
          e.code == 'photo_access_denied') {
        throw const ErrorServicio(
          'Sin permiso para usar la cámara o las fotos. '
          'Actívalo en los ajustes de la aplicación.',
          accion: AccionAjustes.ajustesAplicacion,
        );
      }
      throw ErrorServicio('No se pudo obtener la imagen (${e.code}).');
    } on FileSystemException {
      throw const ErrorServicio(
          'No se pudo guardar la imagen en el dispositivo.');
    } on UnsupportedError {
      throw const ErrorServicio(
          'Esta función no está disponible en este equipo.');
    }
  }

  @override
  Future<void> borrar(String? rutaImagen) async {
    if (rutaImagen == null) return;
    try {
      final archivo = File(rutaImagen);
      if (await archivo.exists()) await archivo.delete();
    } on FileSystemException {
      // Un archivo que no se pudo borrar no debe romper la app.
    }
  }
}
