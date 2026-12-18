#!/bin/bash
# Turns the 1024 px app icon (Resources/AppIcon-1024.png, drawn by scripts/make-icon.swift)
# into Resources/AppIcon.icns and the website icons in docs/assets.
#   swift scripts/make-icon.swift Resources/AppIcon-1024.png   # redraw the icon (optional)
#   scripts/make-icon.sh
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=Resources/AppIcon-1024.png
[[ -f $SRC ]] || { echo "✗ missing $SRC" >&2; exit 1; }

SET=$(mktemp -d)/AppIcon.iconset
mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$SRC" --out "$SET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "$SRC" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Resources/AppIcon.icns
rm -rf "$(dirname "$SET")"

mkdir -p docs/assets
sips -z 512 512 "$SRC" --out docs/assets/icon-512.png >/dev/null
sips -z 256 256 "$SRC" --out docs/assets/icon-256.png >/dev/null
sips -z 180 180 "$SRC" --out docs/assets/icon-180.png >/dev/null
sips -z 64 64 "$SRC" --out docs/assets/favicon.png >/dev/null
echo "✓ Resources/AppIcon.icns and docs/assets icons"
