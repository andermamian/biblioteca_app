import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_tema.dart';
import 'caja_icono.dart';

/// Portada de un libro: la imagen guardada (cámara/galería) o, si no hay
/// imagen o el archivo ya no existe, el icono de libro de siempre.
class PortadaLibro extends StatelessWidget {
  final String? ruta;
  final double ancho;
  final double alto;

  const PortadaLibro({
    super.key,
    required this.ruta,
    this.ancho = 48,
    this.alto = 64,
  });

  @override
  Widget build(BuildContext context) {
    final sinImagen = CajaIcono(icono: Icons.menu_book, tamano: ancho);
    final r = ruta;
    if (r == null) return sinImagen;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        File(r),
        width: ancho,
        height: alto,
        fit: BoxFit.cover,
        // Si el archivo se borró, no se rompe la pantalla.
        errorBuilder: (_, __, ___) => sinImagen,
      ),
    );
  }
}

/// Línea "📍 4.60971, -74.08175" con las coordenadas de un préstamo.
class UbicacionPrestamo extends StatelessWidget {
  final double latitud;
  final double longitud;

  const UbicacionPrestamo({
    super.key,
    required this.latitud,
    required this.longitud,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.place, size: 18, color: AppColores.iconoSuave),
        const SizedBox(width: 6),
        Text(
          'Registrado en ${latitud.toStringAsFixed(5)}, '
          '${longitud.toStringAsFixed(5)}',
          style: const TextStyle(fontSize: 14, color: AppColores.textoSuave),
        ),
      ],
    );
  }
}
