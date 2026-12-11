#!/usr/bin/env bash
# Genera la version instalable (APK de release) de Biblioteca Escolar.
# Uso:   bash tools/generar_apk.sh            -> APK firmado con la llave de depuracion
#        bash tools/generar_apk.sh firmar     -> crea una llave propia y firma el APK con ella
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = "firmar" ] && [ ! -f android/key.properties ]; then
  echo "== Creando la llave de firma (se guarda en ~/biblioteca-escolar-llave.jks) =="
  read -r -s -p "Elige una contrasena para la llave (minimo 6 caracteres): " CLAVE; echo
  keytool -genkey -v -keystore "$HOME/biblioteca-escolar-llave.jks" -storetype JKS \
    -keyalg RSA -keysize 2048 -validity 10000 -alias biblioteca \
    -storepass "$CLAVE" -keypass "$CLAVE" \
    -dname "CN=Anderson Mamian Chicangana, OU=TDS, O=UNAD, L=Puerto Santander, ST=Norte de Santander, C=CO"
  cat > android/key.properties <<EOF
storePassword=$CLAVE
keyPassword=$CLAVE
keyAlias=biblioteca
storeFile=$HOME/biblioteca-escolar-llave.jks
EOF
  echo "Llave creada. android/key.properties esta en .gitignore y no se sube a GitHub."
fi

# EXPONER (Fase 5) ----------------------------------------
# Palabras clave: cuatro pasos en orden, si una prueba falla no genera el APK, release, un solo comando.
# Decir: "Instala dependencias, analiza el código, ejecuta las 37 pruebas y compila el APK de release;
# si una prueba falla, no se genera el APK."
echo "== 1/4 Dependencias =="
flutter pub get
echo "== 2/4 Analisis estatico =="
flutter analyze --no-fatal-infos --no-fatal-warnings
echo "== 3/4 Pruebas automaticas =="
flutter test
echo "== 4/4 APK de release =="
flutter build apk --release

APK="build/app/outputs/flutter-apk/app-release.apk"
VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}')
DESTINO="$HOME/biblioteca_escolar_${VERSION%%+*}.apk"
cp "$APK" "$DESTINO"
echo
echo "APK generado: $APK"
echo "Copia lista para entregar: $DESTINO"
ls -lh "$DESTINO"
sha256sum "$DESTINO"
echo
echo "Instalar en el emulador o telefono conectado:  adb install -r \"$DESTINO\""
