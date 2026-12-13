#!/bin/bash
# Regenerates every level file from its script, then plays each one to prove it can be finished
# and to put signposts along the route (*.arrows.json). Pass level numbers to do only those: 3 is w1-3, 0_3 is w0-3 (the tutorial), 2_3 is w2-3.
cd "$(dirname "$0")" || exit 1
NUMS=
for n in ${@:-0_1 0_2 0_3 0_4 0_5 0_6 1 2 3 4 5 6 7 2_1 2_2 2_3 2_4 2_5 2_6 2_7}; do case $n in *_*) NUMS="$NUMS w$n";; *) NUMS="$NUMS w1_$n";; esac; done
for n in $NUMS; do python3 "$n.py" || exit 1; done
cd ../.. && mkdir -p build
swiftc -O -swift-version 5 -parse-as-library -o build/levelcheck $(find Sources/Core -name '*.swift') tools/Pathfinder.swift tools/LevelCheck.swift 2>&1 | grep error: && exit 1
for n in $NUMS; do ARROWS=1 build/levelcheck Resources "${n/_/-}" || exit 1; done
