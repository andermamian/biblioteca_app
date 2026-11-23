import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path/path.dart' as ruta;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'persistencia/repositorio_sqlite.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';
import 'theme/app_tema.dart';

/// En Linux, Windows y macOS sqflite no existe: se usa sqflite_common_ffi,
/// que ofrece la misma API de SQLite. En Android/iOS se usa sqflite normal.
bool get _esEscritorio =>
    Platform.isLinux || Platform.isWindows || Platform.isMacOS;

/// Abre la base de datos según la plataforma. En escritorio el archivo queda
/// en la carpeta de datos de la app (en Linux: ~/.local/share/...), no en la
/// carpeta desde donde se lanzó el programa.
Future<RepositorioSqlite> _abrirBaseDeDatos() async {
  if (!_esEscritorio) return RepositorioSqlite.abrir();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final carpeta = await getApplicationSupportDirectory();
  await carpeta.create(recursive: true);
  return RepositorioSqlite.abrir(
    rutaArchivo: ruta.join(carpeta.path, 'biblioteca_escolar.db'),
  );
}

/// Punto de entrada: abre la base de datos SQLite, carga los datos y recién
/// entonces dibuja la aplicación.
Future<void> main() async {
  // Necesario para usar plugins (sqflite) antes de runApp().
  WidgetsFlutterBinding.ensureInitialized();

  AppState estado;
  try {
    final repositorio = await _abrirBaseDeDatos();
    estado = AppState(repositorio: repositorio);
    await estado.iniciar();
  } catch (e) {
    // Si la base de datos no abre, la app sigue funcionando en memoria y
    // avisa del problema en vez de cerrarse.
    estado = AppState()
      ..errorPersistencia =
          'No se pudo abrir la base de datos. Los cambios no se guardarán.';
  }
  runApp(BibliotecaApp(estado: estado));
}

/// Widget raíz. Comparte el estado de la aplicación con todas las pantallas
/// mediante [EstadoApp]. Si no se le entrega un [estado] crea uno en memoria
/// (así lo usan las pruebas de widgets).
class BibliotecaApp extends StatefulWidget {
  final AppState? estado;
  const BibliotecaApp({super.key, this.estado});

  @override
  State<BibliotecaApp> createState() => _BibliotecaAppState();
}

class _BibliotecaAppState extends State<BibliotecaApp> {
  late final AppState _estado = widget.estado ?? AppState();
  final _mensajero = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _estado.addListener(_mostrarErrorSiHay);
    // El error de arranque (si lo hubo) se muestra al terminar el primer frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _mostrarErrorSiHay());
  }

  /// Si el estado guardó un error de base de datos, lo muestra en un SnackBar.
  void _mostrarErrorSiHay() {
    final mensaje = _estado.errorPersistencia;
    if (mensaje == null) return;
    _estado.limpiarError();
    _mensajero.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(mensaje),
        backgroundColor: AppColores.rojo,
        duration: const Duration(seconds: 6),
      ));
  }

  @override
  void dispose() {
    _estado.removeListener(_mostrarErrorSiHay);
    // Solo se destruye el estado si lo creó este widget.
    if (widget.estado == null) _estado.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EstadoApp(
      estado: _estado,
      child: MaterialApp(
        title: 'Biblioteca Escolar',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _mensajero,
        theme: crearTema(),
        // Textos de Material (calendario, botones de diálogos) en español.
        locale: const Locale('es', 'CO'),
        supportedLocales: const [Locale('es', 'CO'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HomeScreen(),
      ),
    );
  }
}
