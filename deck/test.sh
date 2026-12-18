#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="$(dirname "$PWD")/vibemis-build"
flatpak build --share=network --filesystem="$PWD:ro" --filesystem="$build" --build-dir="$build" ../VibemisFlatpak bash -ec '
 cd "$1"
 g++ -std=c++17 -fPIC -Iapp/settings -Imoonlight-common-c/moonlight-common-c/src deck/tests.cpp app/settings/deckwifi.cpp app/settings/deckmetrics.cpp $(pkg-config --cflags --libs Qt6Core) -o "$2/tests-deck"
 "$2/tests-deck"
' test "$PWD" "$build"
