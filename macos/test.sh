#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="${BUILD_DIR:-$PWD/build-macos/compatible}"
qt="${QT_ROOT:-$PWD/build-macos/Qt/6.9.3/macos}/lib"
mkdir -p "$build"
clang++ -std=c++17 -arch arm64 -mmacosx-version-min=13.0 -include arm_acle.h \
    -Iapp/settings -Imoonlight-common-c/moonlight-common-c/src \
    deck/tests.cpp app/settings/deckwifi.cpp app/settings/deckmetrics.cpp \
    -F"$qt" -I"$qt/QtCore.framework/Headers" -framework QtCore -framework CoreGraphics \
    -Wl,-rpath,"$qt" -o "$build/tests-profiles"
"$build/tests-profiles"
