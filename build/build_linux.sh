#!/usr/bin/env bash
# Run this to build the Moss Framework on Linux
# (or right-click > "Run as a Program" in your file manager).
cd "$(dirname "$0")" || exit 1
bash ./build_unix.sh "$@"
