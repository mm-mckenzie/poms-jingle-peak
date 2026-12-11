#!/bin/bash
# Builds "dist/Pom's Jingle Peak.dmg": tests → universal app → icon → ad-hoc signature → drag-to-Applications disk image.
set -euo pipefail
cd "$(dirname "$0")"
APP="build/Pom's Jingle Peak.app"
DMG="dist/Pom's Jingle Peak.dmg"

./test.sh
mkdir -p build dist
swiftc -O -o build/makeicon tools/MakeIcon.swift 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
rm -rf build/AppIcon.iconset
build/makeicon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
./build.sh                                   # copies build/AppIcon.icns into the bundle
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "Pom's Jingle Peak" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
echo "DMG: $DMG ($(du -h "$DMG" | cut -f1))"
