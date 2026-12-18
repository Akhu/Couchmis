#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
icons="$(mktemp -d)/Couchmis.iconset"
mkdir "$icons"
for points in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((points * scale))
        name="icon_${points}x${points}"
        if [[ "$scale" == 2 ]]; then name+="@2x"; fi
        if [[ -f "app/res/couchmis-$pixels.png" ]]; then
            cp "app/res/couchmis-$pixels.png" "$icons/$name.png"
        else
            sips -z "$pixels" "$pixels" app/res/couchmis-512.png --out "$icons/$name.png" >/dev/null
        fi
    done
done
iconutil -c icns "$icons" -o app/Couchmis.icns
