#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="${BUILD_DIR:-$PWD/build-macos}"
mkdir -p "$build"
clang++ -std=c++17 -Iapp/settings -Imoonlight-common-c/moonlight-common-c/src \
    deck/tests.cpp app/settings/deckwifi.cpp app/settings/deckmetrics.cpp \
    $(pkg-config --cflags --libs Qt6Core) -framework CoreGraphics -o "$build/tests-profiles"
"$build/tests-profiles"
