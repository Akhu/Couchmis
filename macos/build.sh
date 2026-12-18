#!/bin/bash
set -euo pipefail
src="$(cd "$(dirname "$0")/.." && pwd)"
build="${BUILD_DIR:-$src/build-macos}"
[[ "$(uname -sm)" == "Darwin arm64" ]] || { echo "Run on Apple Silicon without Rosetta" >&2; exit 1; }
prefix="$(brew --prefix)"
export PATH="$prefix/opt/qtbase/bin:$PATH"
export CFLAGS="-I$prefix/opt/ffmpeg@8/include ${CFLAGS:-}"
export CXXFLAGS="-I$prefix/opt/ffmpeg@8/include ${CXXFLAGS:-}"
export LDFLAGS="-L$prefix/opt/ffmpeg@8/lib -L$prefix/opt/openssl@3/lib ${LDFLAGS:-}"
export PKG_CONFIG_PATH="$prefix/opt/ffmpeg@8/lib/pkgconfig:$prefix/opt/openssl@3/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
pkg-config --exists --print-errors openssl sdl2 SDL2_ttf opus libavcodec libavformat libavutil libswscale
mkdir -p "$build"
cd "$build"
qmake -r "$src/vibemis.pro" CONFIG+=release CONFIG+=disable-prebuilts CONFIG+=disable-libplacebo QMAKE_APPLE_DEVICE_ARCHS=arm64
make -j"${JOBS:-6}" release
file app/Couchmis.app/Contents/MacOS/Couchmis
