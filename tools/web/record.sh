#!/bin/bash
# Records the golden replays the browser version is checked against, from the Mac game's own rules.
# Run after any change to Sources/Core or a level file: tools/web/record.sh [level ids…]
set -e
cd "$(dirname "$0")/../.."
mkdir -p build
swiftc -O -swift-version 5 -o build/record $(find Sources/Core -name '*.swift') tools/web/record/main.swift 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
build/record Resources web/test/golden "$@"
