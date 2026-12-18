#!/bin/bash
# Build a signed disk image from an existing release build, then submit it to Apple.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SIGN_IDENTITY:?Set your Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set your notarytool keychain profile}"
build="${BUILD_DIR:-$PWD/build-macos}"
dmg="$build/Couchmis-$(cat app/version.txt)-Apple-Silicon.dmg"
[[ ! -e "$dmg" ]] || { echo "Move the existing image before packaging: $dmg" >&2; exit 1; }
stage="$(mktemp -d "$build/stage.XXXXXXXX")"
app="$stage/Couchmis.app"
ditto "$build/app/Couchmis.app" "$app"
macdeployqt "$app" -qmldir="$PWD/app/gui" -no-codesign
python3 macos/bundle.py "$app"
macos/sign.sh "$app"
macos/notarize.sh "$stage" "$dmg"
