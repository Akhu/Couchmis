#!/bin/bash
set -euo pipefail
stage="${1:?Pass the staging directory containing Couchmis.app}"
dmg="${2:?Pass the output DMG path}"
: "${SIGN_IDENTITY:?Set your Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set your notarytool keychain profile}"
codesign --verify --deep --strict "$stage/Couchmis.app"
if [[ ! -L "$stage/Applications" ]]; then
    ln -s /Applications "$stage/Applications"
fi
hdiutil create -volname Couchmis -srcfolder "$stage" -format UDZO -fs HFS+ "$dmg"
codesign --sign "$SIGN_IDENTITY" --timestamp "$dmg"
xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$dmg"
xcrun stapler validate "$dmg"
spctl --assess --type open --context context:primary-signature --verbose=2 "$dmg"
shasum -a 256 "$dmg"
