import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';

import 'servicios.dart';

/// Coordenadas GPS.
class Ubicacion {
  final double latitud;
  final double longitud;
  const Ubicacion(this.latitud, this.longitud);

  /// Texto corto para mostrar: "4.60971, -74.08175".
  String get texto =>
      '${latitud.toStringAsFixed(5)}, ${longitud.toStringAsFixed(5)}';
}

/// Servicio del dispositivo n.º 2: ubicación GPS (lugar del préstamo).
abstract class ServicioUbicacion {
  /// Pide el permiso si hace falta y devuelve la posición actual.
  /// Lanza [ErrorServicio] si el GPS está apagado, el permiso se negó o
  /// no se obtuvo la posición a tiempo.
  Future<Ubicacion> obtener();

  /// Abre la pantalla de ajustes indicada.
  Future<void> abrirAjustes(AccionAjustes accion);
}

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: tres revisiones en orden (GPS encendido, permiso, pedirlo), bloqueado para siempre, abrir ajustes, limite de 15 segundos.
// Decir: "Primero reviso si el GPS esta encendido, luego el permiso y, si falta, lo pido.
// La posicion se pide con un maximo de 15 segundos para que la app no se quede esperando."
class ServicioUbicacionReal implements ServicioUbicacion {
  @override
  Future<Ubicacion> obtener() async {
    try {
      // 1. ¿El GPS del teléfono está encendido?
      if (!await Geolocator.isLocationServiceEnabled()) {
        // En Linux la ubicación la da GeoClue; si no está, no hay "GPS".
        throw Platform.isLinux
            ? const ErrorServicio(
                'El servicio de ubicación (GeoClue) no está disponible. '
                'Instala geoclue-2.0 e inténtalo de nuevo.')
            : const ErrorServicio(
                'El GPS está apagado. Enciéndelo para registrar la ubicación.',
                accion: AccionAjustes.ajustesUbicacion,
              );
      }

      // 2. ¿La app tiene permiso? Si no, se pide.
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) {
        throw const ErrorServicio(
            'Permiso de ubicación denegado. Vuelve a intentarlo y acéptalo.');
      }
      if (permiso == LocationPermission.deniedForever) {
        throw const ErrorServicio(
          'El permiso de ubicación está bloqueado. '
          'Actívalo en los ajustes de la aplicación.',
          accion: AccionAjustes.ajustesAplicacion,
        );
      }

      // 3. Se pide la posición con un tiempo máximo de espera.
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return Ubicacion(posicion.latitude, posicion.longitude);
    } on ErrorServicio {
      rethrow;
    } on TimeoutException {
      throw const ErrorServicio(
          'No se obtuvo la ubicación a tiempo. Inténtalo de nuevo.');
    } catch (_) {
      throw ErrorServicio(Platform.isLinux
          ? 'No se pudo obtener la ubicación. En Linux depende de GeoClue.'
          : 'No se pudo obtener la ubicación.');
    }
  }

  @override
  Future<void> abrirAjustes(AccionAjustes accion) async {
    try {
      switch (accion) {
        case AccionAjustes.ajustesUbicacion:
          await Geolocator.openLocationSettings();
        case AccionAjustes.ajustesAplicacion:
          await Geolocator.openAppSettings();
        case AccionAjustes.ninguna:
          break;
      }
    } catch (_) {
      // En escritorio no existe esa pantalla de ajustes: no debe romper la app.
    }
  }
}
