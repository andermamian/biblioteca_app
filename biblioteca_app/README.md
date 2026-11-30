# Biblioteca Escolar – Fase 4

Aplicación Flutter para prestar libros en una biblioteca escolar. La Fase 4 agrega
**persistencia con SQLite** y **dos servicios del dispositivo**.

**Curso:** Framework para el Desarrollo de Aplicaciones Móviles (202047929) · UNAD · Grupo 202047929_6
**Autores:** Anderson Mamián Chicangana · Camilo Cerón Ramírez

## Qué se agregó en la Fase 4

| Requisito de la guía | Implementación | Archivos |
|---|---|---|
| CRUD completo en SQLite | Libros: crear, listar/buscar, editar, eliminar. Estudiantes y préstamos también se guardan | `lib/persistencia/` |
| Servicio 1: cámara y galería | Portada del libro (`image_picker`), copiada a la carpeta privada de la app | `lib/servicios/servicio_imagen.dart` |
| Servicio 2: GPS | Ubicación donde se registra un préstamo (`geolocator`) | `lib/servicios/servicio_ubicacion.dart` |
| Permisos | El GPS pide el permiso en ejecución; cámara/galería manejan el rechazo; ambos ofrecen abrir los ajustes | `servicios.dart`, `AndroidManifest.xml` |
| Manejo de errores | `ErrorPersistencia` y `ErrorServicio`; la app muestra SnackBar o mensajes en el formulario, no se cierra | `repositorio.dart`, `main.dart` |
| Pruebas | Unitarias (repositorio y estado) y de widgets (servicios falsos) | `test/` |

### Cómo está organizado

```
lib/
  persistencia/   Repositorio (contrato) · RepositorioSqlite · RepositorioMemoria (pruebas) · Mapeo
  servicios/      ServicioImagen · ServicioUbicacion · Servicios (agrupa y permite falsos)
  state/          AppState: cada cambio actualiza la pantalla y se guarda en SQLite en orden
```

- `AppState` solo conoce el contrato `Repositorio`; así las pruebas usan `RepositorioMemoria`
  sin necesitar SQLite ni un emulador.
- La primera vez que se abre la app se crea `biblioteca.db` con las tablas `libros`,
  `estudiantes` y `prestamos` y los datos de ejemplo. Después se leen de la base.
- Reglas conservadas: no se elimina un libro con préstamos sin devolver, no se elimina un
  estudiante con préstamos, los códigos son únicos. Al eliminar un libro se borra también su
  historial devuelto (`ON DELETE CASCADE`). Si se cambia el código de un libro, sus préstamos
  lo siguen (`ON UPDATE CASCADE`).

## Instalación en Linux Mint (escritorio)

La misma app corre como programa de escritorio en Linux Mint. Cambia solo la capa de
plataforma: SQLite usa `sqflite_common_ffi` (misma API que `sqflite`) y la cámara no existe,
así que la portada se elige desde la **galería** (selector de archivos).

1. Instalar Flutter (una sola vez):
   ```bash
   sudo apt-get update && sudo apt-get install -y git curl unzip xz-utils zip
   mkdir -p ~/development && git clone https://github.com/flutter/flutter.git -b stable ~/development/flutter
   echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.bashrc
   source ~/.bashrc
   flutter doctor
   ```
2. Descomprimir el proyecto y, dentro de la carpeta `biblioteca_app`:
   ```bash
   bash tools/configurar_linux.sh
   ```
   Instala los paquetes del sistema, crea la carpeta `linux/`, baja las dependencias y
   ejecuta `flutter test`.
3. Abrir la aplicación:
   ```bash
   flutter run -d linux
   ```

### Ejecutar en el emulador de Android desde Linux Mint

```bash
bash tools/configurar_android.sh      # SDK, emulador "biblioteca_pixel", permisos (una sola vez)
source ~/.bashrc
flutter emulators --launch biblioteca_pixel
flutter run -d emulator-5554
```

Ubicación de prueba: `adb emu geo fix -72.4167 8.3667`. Con el emulador la cámara, el GPS y los
permisos funcionan como en un teléfono. El emulador necesita la virtualización (SVM) activa en la BIOS.

### Dónde se guardan los datos en Linux

- Base de datos: `~/.local/share/com.example.biblioteca_app/biblioteca_escolar.db`
  (si no está ahí: `find ~/.local/share -name biblioteca_escolar.db`).
- Portadas: carpeta `portadas` junto a la base de datos.
- Ver la persistencia desde la terminal:
  ```bash
  sudo apt install -y sqlite3
  sqlite3 ~/.local/share/com.example.biblioteca_app/biblioteca_escolar.db "SELECT codigo, titulo FROM libros;"
  ```

### Servicios del dispositivo según la plataforma

| Servicio | Android (emulador/teléfono) | Linux Mint |
|---|---|---|
| Galería (`image_picker`) | Sí | Sí (selector de archivos) |
| Cámara (`image_picker`) | Sí | No: el botón *Cámara* no se muestra |
| Ubicación (`geolocator`) | GPS del dispositivo, permiso en ejecución | Servicio GeoClue (`geoclue-2.0`); puede no responder en un PC sin Wi-Fi o sin permiso de GeoClue |
| SQLite | `sqflite` | `sqflite_common_ffi` + `libsqlite3` |

Si la ubicación falla en Linux, la app muestra el mensaje de error y no se cierra (manejo de
errores de la Fase 4). Para la demostración de cámara y GPS con permisos reales conviene usar el
emulador de Android.

## Instalación en Windows con emulador de Android

1. Copiar el proyecto a una ruta **sin tildes ni espacios** (Gradle falla con "Móviles"):
   ```powershell
   robocopy "C:\Users\usuario\OneDrive - Universidad Nacional Abierta y a Distancia\Documents\7 semestre\Framework para el Desarrollo de Aplicaciones Móviles\biblioteca_app" C:\dev\biblioteca_app /MIR
   cd C:\dev\biblioteca_app
   ```
2. Si la carpeta `android` no existe: `flutter create .`
3. Agregar los permisos de Android (una sola vez):
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\configurar_android.ps1
   ```
   Agrega `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` y `CAMERA` a
   `android/app/src/main/AndroidManifest.xml` (antes de `<application`).
4. Instalar y ejecutar:
   ```powershell
   flutter clean
   flutter pub get
   flutter test
   flutter run -d emulator-5554
   ```

## Probar en el emulador

- **Cámara:** el emulador usa una cámara virtual (escena 3D). Catálogo → Nuevo libro → *Cámara*.
- **Galería:** arrastra una imagen a la ventana del emulador para tenerla en *Fotos*; luego *Galería*.
- **GPS:** `⋯` (Extended controls) → *Location* → elegir un punto → *Send*. Préstamos → Nuevo
  préstamo → *Obtener ubicación*. En el primer uso Android pregunta el permiso.
- **Persistencia:** crea o edita un libro, cierra la app por completo (deslizar desde recientes)
  y vuelve a abrirla: los cambios siguen ahí.
- **Errores:** niega el permiso de ubicación → aparece el mensaje y el botón *Abrir ajustes*.
  Apaga el GPS del emulador → mensaje "El GPS está apagado".

## Pruebas automáticas

`flutter test` ejecuta:

- `persistencia_test.dart`: CRUD completo, persistencia tras reabrir, cascada de códigos, errores.
- `servicios_test.dart`: formularios con cámara/galería/GPS falsos, errores y SnackBar.
- `sqlite_escritorio_test.dart`: SQLite real en el computador (ver más abajo).
- Pruebas de la Fase 3 (validadores, estado, menú y formulario).

`sqlite_escritorio_test.dart` ejercita SQLite real (CRUD, persistencia al reabrir, claves foráneas) con un archivo temporal; necesita `libsqlite3` y solo corre en escritorio. Las demás pruebas usan el repositorio en memoria.

## Versión instalable (Fase 5)

Versión **1.3.0+4**. La app se instala como **Biblioteca Escolar**.

```bash
bash tools/generar_apk.sh            # dependencias, análisis, pruebas y APK de release
bash tools/generar_apk.sh firmar     # igual, pero firmando con una llave propia
```

El script deja el APK en `build/app/outputs/flutter-apk/app-release.apk` y una copia en
`~/biblioteca_escolar_1.3.0.apk`. Para instalarlo en el emulador o en un teléfono con
depuración USB: `adb install -r ~/biblioteca_escolar_1.3.0.apk`.

### Firmar la versión de release

Sin `android/key.properties` el APK se firma con la llave de depuración (sirve para probar).
Con `bash tools/generar_apk.sh firmar` se crea `~/biblioteca-escolar-llave.jks` y
`android/key.properties`; `build.gradle.kts` lo detecta y firma con esa llave. Ambos archivos
están en `.gitignore` y no se suben al repositorio. Guarda la llave: sin ella no se puede
actualizar la app con la misma firma (Flutter, s. f., *Build and release an Android app*).
