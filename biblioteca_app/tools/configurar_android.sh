#!/usr/bin/env bash
# Prepara el emulador de Android en Linux Mint y deja el proyecto listo para
# ejecutarse en él. Uso: desde la carpeta del proyecto (donde está pubspec.yaml):
#     bash tools/configurar_android.sh
set -euo pipefail

[ -f pubspec.yaml ] || { echo "Ejecuta este script dentro de la carpeta del proyecto (donde está pubspec.yaml)."; exit 1; }
command -v flutter >/dev/null || { echo "No encuentro Flutter en el PATH."; exit 1; }

SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
CMDLINE_BUILD=14742923          # número de las "command line tools" de Google
AVD=biblioteca_pixel
IMAGEN="system-images;android-36;google_apis;x86_64"
JDK=/usr/lib/jvm/java-17-openjdk-amd64

echo "==> 1/7 Paquetes del sistema (pide tu contraseña)"
sudo apt-get update
sudo apt-get install -y openjdk-17-jdk qemu-kvm cpu-checker unzip curl
sudo apt-get install -y libpulse0 libgl1 libnss3 libxcomposite1 libxcursor1 libxi6 libxtst6 libasound2t64 || true
sudo adduser "$USER" kvm || true
if [ "$(grep -E -c '(vmx|svm)' /proc/cpuinfo)" = "0" ]; then
  echo "AVISO: la virtualización (SVM/VT-x) está apagada en la BIOS. El emulador irá muy lento o no abrirá."
fi

echo "==> 2/7 Herramientas de línea de comandos de Android"
mkdir -p "$SDK/cmdline-tools"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  TMP="$(mktemp -d)"
  curl -fL -o "$TMP/cmd.zip" "https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_BUILD}_latest.zip"
  unzip -q "$TMP/cmd.zip" -d "$TMP"
  rm -rf "$SDK/cmdline-tools/latest"
  mv "$TMP/cmdline-tools" "$SDK/cmdline-tools/latest"
  rm -rf "$TMP"
fi
export ANDROID_HOME="$SDK"
export PATH="$SDK/cmdline-tools/latest/bin:$SDK/platform-tools:$SDK/emulator:$PATH"
if ! grep -q 'ANDROID_HOME' "$HOME/.bashrc"; then
  {
    echo "export ANDROID_HOME=\"$SDK\""
    echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"'
  } >> "$HOME/.bashrc"
fi

echo "==> 3/7 Licencias y componentes del SDK"
yes | sdkmanager --licenses >/dev/null || true
sdkmanager "platform-tools" "emulator" "platforms;android-36" "$IMAGEN"

echo "==> 4/7 Configurar Flutter"
flutter config --android-sdk "$SDK" --jdk-dir "$JDK"
yes | flutter doctor --android-licenses >/dev/null || true

echo "==> 5/7 Crear el emulador '$AVD'"
if ! avdmanager list avd | grep -q "Name: $AVD"; then
  echo no | avdmanager create avd -n "$AVD" -k "$IMAGEN" -d pixel_9_pro --force \
    || echo no | avdmanager create avd -n "$AVD" -k "$IMAGEN" -d pixel_6 --force
fi

echo "==> 6/7 Carpeta android/ y permisos del proyecto"
if [ ! -d android ]; then
  flutter create --platforms=android --org com.example --project-name biblioteca_app .
fi
python3 - <<'PY'
import re
ruta = "android/app/src/main/AndroidManifest.xml"
t = open(ruta, encoding="utf-8").read()
permisos = ["android.permission.ACCESS_FINE_LOCATION",
            "android.permission.ACCESS_COARSE_LOCATION",
            "android.permission.CAMERA"]
nuevos = [p for p in permisos if p not in t]
if nuevos:
    bloque = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in nuevos)
    t = re.sub(r"(\s*)<application", "\n" + bloque + "\n    <application", t, count=1)
    open(ruta, "w", encoding="utf-8").write(t)
    print("Permisos agregados:", len(nuevos))
else:
    print("El manifiesto ya tiene los permisos.")
PY

echo "==> 7/7 Dependencias"
flutter pub get

echo
echo "Listo. Si /dev/kvm no te deja entrar, cierra sesión y vuelve a entrar (grupo kvm)."
echo "Para ejecutar en el emulador:"
echo "   source ~/.bashrc"
echo "   flutter emulators --launch $AVD"
echo "   flutter run -d emulator-5554"
echo "GPS de prueba (Puerto Santander):  adb emu geo fix -72.4167 8.3667"
