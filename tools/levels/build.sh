#!/bin/bash
# Regenerates every level file from its script, then plays each one to prove it can be finished
# and to put signposts along the route (w1_N.arrows.json). Pass level numbers to do only those.
cd "$(dirname "$0")" || exit 1
NUMS=${@:-1 2 3 4 5 6 7}
for n in $NUMS; do python3 "w1_$n.py" || exit 1; done
cd ../.. && mkdir -p build
swiftc -O -swift-version 5 -parse-as-library -o build/levelcheck $(find Sources/Core -name '*.swift') tools/Pathfinder.swift tools/LevelCheck.swift 2>&1 | grep error: && exit 1
for n in $NUMS; do ARROWS=1 build/levelcheck Resources "w1-$n" || exit 1; done
