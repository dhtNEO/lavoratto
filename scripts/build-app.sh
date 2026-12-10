#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

export TMPDIR="${TMPDIR:-/tmp}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"

echo "1/4 Compilando LavorattoAtelie (release)..."
swift build -c release --disable-sandbox

BIN_DIR="$(swift build -c release --disable-sandbox --show-bin-path)"
BIN_PATH="$BIN_DIR/LavorattoAtelie"
RESOURCE_BUNDLE="$BIN_DIR/LavorattoAtelie_LavorattoAtelie.bundle"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Erro: binário não encontrado em $BIN_PATH"
  exit 1
fi

APP_NAME="Lavoratto Ateliê"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
ICNS_PATH="$RESOURCES_DIR/AppIcon.icns"

rm -rf "$APP_BUNDLE" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "2/4 Gerando ícone exclusivo do Ateliê..."
rm -rf "$ICONSET_DIR"
swift "$ROOT_DIR/scripts/generate-icon.swift" "$ICNS_PATH"

echo "3/4 Montando bundle .app..."
cp "$BIN_PATH" "$MACOS_DIR/LavorattoAtelie"
chmod +x "$MACOS_DIR/LavorattoAtelie"
if [[ -d "$RESOURCE_BUNDLE" ]]; then
  cp -R "$RESOURCE_BUNDLE" "$RESOURCES_DIR/"
else
  echo "Aviso: resource bundle não encontrado em $RESOURCE_BUNDLE"
fi

cat > "$CONTENTS_DIR/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>pt-BR</string>
  <key>CFBundleDisplayName</key>
  <string>Lavoratto Ateliê</string>
  <key>CFBundleExecutable</key>
  <string>LavorattoAtelie</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>br.com.lavoratto.atelie</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Lavoratto Ateliê</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>15.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

echo "4/4 Assinando localmente..."
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "Pronto! App gerado em: $APP_BUNDLE"
