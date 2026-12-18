#!/bin/bash
set -euo pipefail
src="$(cd "$(dirname "$0")/.." && pwd)"
root="$(dirname "$src")"
cd "$root"
dest=VibemisFlatpak
id=io.github.akhu.VibemisDeck
test -x "$dest/files/bin/vibemis"
install -Dm644 "$src/app/res/vibemis-mark-256.png" "$dest/files/share/icons/hicolor/256x256/apps/$id.png"
install -Dm644 "$src/LICENSE" "$dest/files/share/licenses/$id/LICENSE"
install -Dm644 "$root/SDL_ttf/LICENSE.txt" "$dest/files/share/licenses/$id/SDL_ttf.txt"
mkdir -p "$dest/files/share/applications"
cat >"$dest/files/share/applications/$id.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Vibemis Deck
Exec=vibemis
Icon=$id
Categories=Game;Network;
Terminal=false
EOF
if ! grep -q "^command=vibemis$" "$dest/metadata"; then
flatpak build-finish --command=vibemis --share=network --share=ipc \
  --socket=x11 --socket=wayland --socket=pulseaudio --device=dri --device=input \
  --filesystem=/run/udev:ro --filesystem=xdg-run/gamescope-0:ro \
  --talk-name=org.freedesktop.ScreenSaver --env=QT_QPA_PLATFORM=xcb --env=SDL_VIDEODRIVER=x11 \
  --env=QT_QUICK_CONTROLS_STYLE=Material "$dest"
fi
flatpak build-export VibemisRepo "$dest"
flatpak build-bundle VibemisRepo VibemisDeck.flatpak "$id"
flatpak install --user --noninteractive --no-related --reinstall --bundle VibemisDeck.flatpak
