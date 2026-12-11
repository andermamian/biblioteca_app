import 'package:biblioteca_app/main.dart';
import 'package:biblioteca_app/servicios/servicios.dart';
import 'package:biblioteca_app/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos/servicios_falsos.dart';

/// Pantalla grande para que los formularios entren completos en la prueba.
void pantallaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: servicios falsos, permiso denegado, GPS apagado, mensajes y acción de ajustes.
// Decir: "Pruebo los servicios con versiones falsas, sin necesitar un teléfono real."
void main() {
  test('Ubicacion.texto muestra 5 decimales', () {
    expect(const Ubicacion(4.609710, -74.081750).texto, '4.60971, -74.08175');
  });

  testWidgets('el formulario de libro elige la portada desde la galería',
      (tester) async {
    pantallaGrande(tester);
    final imagen = ImagenFalsa();
    final estado = AppState(servicios: serviciosFalsos(imagen));
    await tester.pumpWidget(BibliotecaApp(estado: estado));

    await tester.tap(find.text('Catálogo de libros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo libro'));
    await tester.pumpAndSettle();

    expect(find.text('Portada (opcional)'), findsOneWidget);
    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();

    expect(imagen.llamadasGaleria, 1);
    expect(find.text('Portada seleccionada'), findsOneWidget);
  });

  testWidgets('sin cámara (escritorio) solo se ofrece la galería',
      (tester) async {
    pantallaGrande(tester);
    final imagen = ImagenFalsa()..camaraDisponible = false;
    final estado = AppState(servicios: serviciosFalsos(imagen));
    await tester.pumpWidget(BibliotecaApp(estado: estado));

    await tester.tap(find.text('Catálogo de libros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo libro'));
    await tester.pumpAndSettle();

    expect(find.text('Cámara'), findsNothing);
    expect(find.text('Galería'), findsOneWidget);
  });

  testWidgets('si la cámara falla se muestra el error y los ajustes',
      (tester) async {
    pantallaGrande(tester);
    final imagen = ImagenFalsa()
      ..error = const ErrorServicio(
        'Sin permiso para usar la cámara.',
        accion: AccionAjustes.ajustesAplicacion,
      );
    final estado = AppState(servicios: serviciosFalsos(imagen));
    await tester.pumpWidget(BibliotecaApp(estado: estado));

    await tester.tap(find.text('Catálogo de libros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo libro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cámara'));
    await tester.pumpAndSettle();

    expect(find.text('Sin permiso para usar la cámara.'), findsOneWidget);
    expect(find.text('Abrir ajustes'), findsOneWidget);
  });

  testWidgets('el formulario de préstamo obtiene la ubicación GPS',
      (tester) async {
    pantallaGrande(tester);
    final estado = AppState(servicios: serviciosFalsos());
    await tester.pumpWidget(BibliotecaApp(estado: estado));

    await tester.tap(find.text('Préstamos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo préstamo'));
    await tester.pumpAndSettle();

    expect(find.text('Ubicación (opcional)'), findsOneWidget);
    await tester.tap(find.text('Obtener ubicación'));
    await tester.pumpAndSettle();

    expect(find.text('4.60971, -74.08175'), findsOneWidget);
  });

  testWidgets('si el GPS está apagado se explica y se ofrece abrir ajustes',
      (tester) async {
    pantallaGrande(tester);
    final gps = UbicacionFalsa()
      ..error = const ErrorServicio(
        'El GPS está apagado.',
        accion: AccionAjustes.ajustesUbicacion,
      );
    final estado = AppState(servicios: serviciosFalsos(null, gps));
    await tester.pumpWidget(BibliotecaApp(estado: estado));

    await tester.tap(find.text('Préstamos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo préstamo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obtener ubicación'));
    await tester.pumpAndSettle();

    expect(find.text('El GPS está apagado.'), findsOneWidget);
    await tester.tap(find.text('Abrir ajustes'));
    await tester.pumpAndSettle();
    expect(gps.ajustesAbiertos, [AccionAjustes.ajustesUbicacion]);
  });

  testWidgets('un error de base de datos se muestra en un SnackBar',
      (tester) async {
    pantallaGrande(tester);
    final estado = AppState(servicios: serviciosFalsos())
      ..errorPersistencia = 'No se pudo guardar el libro';
    await tester.pumpWidget(BibliotecaApp(estado: estado));
    await tester.pump();
    await tester.pump();

    expect(find.text('No se pudo guardar el libro'), findsOneWidget);
    expect(estado.errorPersistencia, isNull); // ya se mostró
  });
}
