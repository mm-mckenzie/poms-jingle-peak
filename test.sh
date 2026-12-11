#!/bin/bash
# Builds and runs the Core unit tests (no XCTest/SwiftPM needed).
set -e
cd "$(dirname "$0")"
mkdir -p build && rm -f build/tests
swiftc -O -swift-version 5 -o build/tests $(find Sources/Core Tests -name '*.swift' -not -path '*/fixtures/*') 2>&1 | grep -v 'libswiftCompatibilityPacks' || true
[ -x build/tests ] || exit 1
build/tests "$@"
