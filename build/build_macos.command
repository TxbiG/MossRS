#!/usr/bin/env bash
# Double-click this file in Finder to build the Moss Framework on macOS.
cd "$(dirname "$0")" || exit 1
bash ./build_unix.sh "$@"
