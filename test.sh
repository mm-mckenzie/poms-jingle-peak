#!/bin/bash
# Builds and runs the Core unit tests (no XCTest/SwiftPM needed), then checks every level.
set -e
cd "$(dirname "$0")"
mkdir -p build && rm -f build/tests build/levelcheck
CORE=$(find Sources/Core -name '*.swift')
swiftc -O -swift-version 5 -o build/tests $CORE tools/Pathfinder.swift $(find Tests -name '*.swift' -not -path '*/fixtures/*') 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
[ -x build/tests ] || exit 1
build/tests "$@"
if [ $# -eq 0 ]; then
  swiftc -O -swift-version 5 -parse-as-library -o build/levelcheck $CORE tools/Pathfinder.swift tools/LevelCheck.swift 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
  [ -x build/levelcheck ] || exit 1
  build/levelcheck Resources
fi
