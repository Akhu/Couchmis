#!/bin/bash
set -euo pipefail
src="$(cd "$(dirname "$0")/.." && pwd)"
build="${BUILD_DIR:-$src/build-macos/compatible}"
qt="${QT_ROOT:-$src/build-macos/Qt/6.9.3/macos}"
export PATH="$qt/bin:/usr/bin:/bin:/usr/sbin:/sbin"
[[ -x "$qt/bin/qmake" && -f "$src/libs/mac/lib/libSDL3.dylib" ]] || { echo "Install Qt and Moonlight dependencies first" >&2; exit 1; }
mkdir -p "$build"
cd "$build"
qmake -r "$src/vibemis.pro" CONFIG+=release "QMAKE_CXXFLAGS+=-include arm_acle.h" QMAKE_APPLE_DEVICE_ARCHS=arm64 QMAKE_MACOSX_DEPLOYMENT_TARGET=13.0
make -j"${JOBS:-7}" release
file app/Couchmis.app/Contents/MacOS/Couchmis
