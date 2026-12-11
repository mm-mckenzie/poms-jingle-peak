#!/bin/bash
# Builds "build/Pom's Jingle Peak.app" (universal arm64 + x86_64; pass --arm64-only for a fast dev build).
set -e
cd "$(dirname "$0")"
APP="build/Pom's Jingle Peak.app"
EXE=PomsJinglePeak
SRC=$(find Sources -name '*.swift')
mkdir -p build/obj
ARCHS="arm64 x86_64"
[ "$1" == "--arm64-only" ] && ARCHS="arm64"
BINS=()
for A in $ARCHS; do
  swiftc -O -swift-version 5 -target $A-apple-macos13 -o build/obj/$EXE-$A $SRC 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
  [ -x build/obj/$EXE-$A ] || { echo "build failed for $A"; exit 1; }
  BINS+=(build/obj/$EXE-$A)
done
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create "${BINS[@]}" -output "$APP/Contents/MacOS/$EXE"
cp Resources/Info.plist "$APP/Contents/Info.plist"
[ -f Resources/worlds.json ] && cp Resources/worlds.json "$APP/Contents/Resources/"
[ -d Resources/levels ] && cp -R Resources/levels "$APP/Contents/Resources/"
[ -f build/AppIcon.icns ] && cp build/AppIcon.icns "$APP/Contents/Resources/"
rm -f build/obj/$EXE-*
echo "built: $APP ($(lipo -archs "$APP/Contents/MacOS/$EXE"))"
