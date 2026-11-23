#!/usr/bin/env bash
# Prepara y prueba la Biblioteca Escolar (Fase 4) en Linux Mint.
# Uso, desde la carpeta del proyecto:   bash tools/configurar_linux.sh
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  echo "No encuentro Flutter. Instálalo primero (ver README, sección Linux Mint)."
  exit 1
fi

echo "==> 1/5 Paquetes del sistema (pide tu contraseña)"
sudo apt-get update
sudo apt-get install -y build-essential clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev libsqlite3-dev geoclue-2.0 \
  curl git unzip xz-utils zip libglu1-mesa

echo "==> 2/5 Activar escritorio Linux en Flutter"
flutter config --enable-linux-desktop

echo "==> 3/5 Carpeta linux/ del proyecto"
if [ ! -d linux ]; then
  flutter create --platforms=linux --org com.example --project-name biblioteca_app .
fi
# Título de la ventana
if [ -f linux/runner/my_application.cc ]; then
  sed -i '/set_title/ s/"biblioteca_app"/"Biblioteca Escolar"/' linux/runner/my_application.cc
fi

echo "==> 4/5 Dependencias"
flutter pub get

echo "==> 5/5 Pruebas automáticas"
flutter test

echo
echo "Listo. Para abrir la aplicación:   flutter run -d linux"
