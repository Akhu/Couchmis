#!/bin/bash
# Build a signed disk image from an existing release build, then submit it to Apple.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
    --ad-hoc) export SIGN_IDENTITY=- ;;
    "")
        : "${SIGN_IDENTITY:?Set your Developer ID Application identity}"
        : "${NOTARY_PROFILE:?Set your notarytool keychain profile}"
        ;;
    *) echo "Usage: macos/package.sh [--ad-hoc]" >&2; exit 2 ;;
esac
build="${BUILD_DIR:-$PWD/build-macos/compatible}"
qt="${QT_ROOT:-$PWD/build-macos/Qt/6.9.3/macos}"
export PATH="$qt/bin:/usr/bin:/bin:/usr/sbin:/sbin"
[[ -x "$qt/bin/macdeployqt" ]] || { echo "Missing Qt deployment tools" >&2; exit 1; }
dmg="$build/Couchmis-$(cat app/version.txt)-Apple-Silicon.dmg"
[[ ! -e "$dmg" ]] || { echo "Move the existing image before packaging: $dmg" >&2; exit 1; }
stage="$(mktemp -d "$build/stage.XXXXXXXX")"
app="$stage/Couchmis.app"
ditto "$build/app/Couchmis.app" "$app"
macdeployqt "$app" -qmldir="$PWD/app/gui"
python3 macos/bundle.py "$app"
minimum="$(plutil -extract LSMinimumSystemVersion raw "$app/Contents/Info.plist")"
[[ "$minimum" == 13.0 ]] || { echo "Unexpected deployment target $minimum" >&2; exit 1; }
macos/sign.sh "$app"
if [[ "${1:-}" == --ad-hoc ]]; then
    codesign -dv "$app" 2>&1 | grep 'Signature=adhoc'
    ln -s /Applications "$stage/Applications"
    hdiutil create -volname Couchmis -srcfolder "$stage" -format UDZO -fs HFS+ "$dmg"
    hdiutil verify "$dmg"
else
    macos/notarize.sh "$stage" "$dmg"
fi
