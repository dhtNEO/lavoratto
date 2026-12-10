#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${1:-1.0.0}"
VERSION="${VERSION#v}"
APP_BUILD="${APP_BUILD:-1}"

APP_VERSION="$VERSION" APP_BUILD="$APP_BUILD" "$ROOT_DIR/scripts/build-app.sh"

APP_NAME="Lavoratto Fragrances"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
STAGING_DIR="$BUILD_DIR/dmg-staging"
DMG_NAME="Lavoratto-Fragrances-v${VERSION}.dmg"
DMG_PATH="$BUILD_DIR/$DMG_NAME"
SHA_PATH="$DMG_PATH.sha256"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "Erro: bundle não encontrado em $APP_BUNDLE"
  exit 1
fi

echo "1/3 Preparando staging do DMG..."
rm -rf "$STAGING_DIR" "$DMG_PATH" "$SHA_PATH"
mkdir -p "$STAGING_DIR"
cp -R "$APP_BUNDLE" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

echo "2/3 Gerando imagem $DMG_NAME..."
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "3/3 Verificando DMG e gerando SHA-256..."
hdiutil verify "$DMG_PATH"
(
  cd "$BUILD_DIR"
  shasum -a 256 "$DMG_NAME" > "${DMG_NAME}.sha256"
)
rm -rf "$STAGING_DIR"

echo "Pronto!"
echo "DMG:     $DMG_PATH"
echo "SHA-256: $SHA_PATH"
