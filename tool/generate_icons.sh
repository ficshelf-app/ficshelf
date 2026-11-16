#!/usr/bin/env bash
# Regenerates every raster app icon from assets/icon/icon.svg (needs ImageMagick).
# The Android adaptive layers are the hand-written vector drawable
# android/app/src/main/res/drawable/ic_launcher_foreground.xml; keep it in sync with the SVG.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

magick -background none -density 960 assets/icon/icon.svg -resize 1080x1080 "$tmp/full.png"
magick "$tmp/full.png" -crop 720x720+180+180 +repage "$tmp/tight.png"
magick "$tmp/full.png" -crop 900x900+90+90 +repage "$tmp/maskable.png"

square() { magick "$tmp/tight.png" -filter Lanczos -resize "$2x$2" -alpha off "$1"; }
maskable() { magick "$tmp/maskable.png" -filter Lanczos -resize "$2x$2" -alpha off "$1"; }
rounded() {
  magick "$tmp/tight.png" -filter Lanczos -resize "$2x$2" \
    \( +clone -alpha extract -fill black -colorize 100 -fill white \
       -draw "roundrectangle 0,0,$(($2 - 1)),$(($2 - 1)),$(($2 / 5)),$(($2 / 5))" \) \
    -alpha off -compose CopyOpacity -composite "$1"
}

ios=ios/Runner/Assets.xcassets/AppIcon.appiconset
while read -r name size; do square "$ios/$name.png" "$size"; done <<'EOF'
AppIcon-20@2x 40
AppIcon-20@2x~ipad 40
AppIcon-20@3x 60
AppIcon-20~ipad 20
AppIcon-29 29
AppIcon-29@2x 58
AppIcon-29@2x~ipad 58
AppIcon-29@3x 87
AppIcon-29~ipad 29
AppIcon-40@2x 80
AppIcon-40@2x~ipad 80
AppIcon-40@3x 120
AppIcon-40~ipad 40
AppIcon-60@2x~car 120
AppIcon-60@3x~car 180
AppIcon-83.5@2x~ipad 167
AppIcon@2x 120
AppIcon@2x~ipad 152
AppIcon@3x 180
AppIcon~ios-marketing 1024
AppIcon~ipad 76
EOF

square web/apple-touch-icon.png 180
square web/icons/Icon-192.png 192
square web/icons/Icon-512.png 512
maskable web/icons/icon-192-maskable.png 192
maskable web/icons/icon-512-maskable.png 512
magick \( "$tmp/tight.png" -resize 16x16 \) \( "$tmp/tight.png" -resize 32x32 \) \( "$tmp/tight.png" -resize 48x48 \) web/favicon.ico

res=android/app/src/main/res
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  rounded "$res/mipmap-${pair%%:*}/ic_launcher.png" "${pair##*:}"
done
