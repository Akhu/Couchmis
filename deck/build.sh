#!/bin/bash
set -euo pipefail
src="$(cd "$(dirname "$0")/.." && pwd)"
root="$(dirname "$src")"
build="$root/vibemis-build"
dest="$root/VibemisFlatpak"
mkdir -p "$build"
if ! test -f "$dest/metadata"; then
 flatpak build-init "$dest" io.github.akhu.VibemisDeck org.kde.Sdk org.kde.Platform 6.10
fi
flatpak build --filesystem="$src:ro" --filesystem="$root/SDL_ttf:ro" --filesystem="$build" --build-dir="$build" "$dest" bash -ec '
 cmake -S "$1" -B ttf -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/app -DCMAKE_INSTALL_LIBDIR=lib -DSDL2TTF_VENDORED=OFF -DSDL2TTF_SAMPLES=OFF -DSDL2TTF_INSTALL=ON
 cmake --build ttf -j4
 cmake --install ttf
 export PKG_CONFIG_PATH=/app/lib/pkgconfig:$PKG_CONFIG_PATH
 qmake6 -r "$2/vibemis.pro" CONFIG+=release CONFIG+=disable-libplacebo CONFIG+=no_qt_rpath QMAKE_LFLAGS+=-Wl,--enable-new-dtags QMAKE_CXXFLAGS+=-fPIC
 make -j5
 install -Dm755 app/vibemis /app/bin/vibemis
 strip /app/bin/vibemis
' build "$root/SDL_ttf" "$src"
