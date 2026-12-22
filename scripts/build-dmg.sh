#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-1.0.0}"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/Tare.app"
DMG_PATH="$DIST_DIR/Tare-${VERSION}.dmg"
STAGING_DIR="$DIST_DIR/dmg-staging"

if [ ! -d "$APP_BUNDLE" ]; then
  VERSION="$VERSION" "$ROOT_DIR/scripts/build-app.sh"
fi

rm -rf "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$STAGING_DIR"
cp -R "$APP_BUNDLE" "$STAGING_DIR/Tare.app"
ln -s /Applications "$STAGING_DIR/Applications"

echo "==> Packaging $DMG_PATH..."
hdiutil create -volname "Tare" -srcfolder "$STAGING_DIR" -ov -format UDZO "$DMG_PATH"
rm -rf "$STAGING_DIR"

CLI_TARBALL="$DIST_DIR/tare-cli-${VERSION}-macos.tar.gz"
tar -czf "$CLI_TARBALL" -C "$DIST_DIR" tare

cd "$DIST_DIR"
shasum -a 256 "$(basename "$DMG_PATH")" "$(basename "$CLI_TARBALL")" > SHA256SUMS.txt
cat SHA256SUMS.txt
