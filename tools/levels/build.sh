#!/bin/bash
# Regenerates every level file from its script.
cd "$(dirname "$0")" && for f in w1_*.py; do python3 "$f" || exit 1; done
