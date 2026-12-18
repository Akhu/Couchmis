#!/bin/bash
set -euo pipefail
app="${1:?Pass the staged Couchmis.app path}"
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to your Developer ID Application identity}"
flags=(--options runtime --timestamp)
if [[ "$SIGN_IDENTITY" == "-" ]]; then
    flags=(--timestamp=none)
fi
find "$app/Contents/Frameworks" "$app/Contents/PlugIns" \
    \( -type f -name '*.dylib' -o -type d -name '*.framework' \) -print0 |
    xargs -0 -P 6 -n 1 codesign --force "${flags[@]}" --sign "$SIGN_IDENTITY"
codesign --force "${flags[@]}" --sign "$SIGN_IDENTITY" "$app"
codesign --verify --deep --strict --verbose=1 "$app"
