#!/usr/bin/env bash
set -euo pipefail

# Converts every PNG in characters/ to JPEG (.jpeg)
# Preserves all character folder names and base file names.
# Usage:
#   bash convert_png_to_jpeg.sh            # convert and remove original PNGs
#   bash convert_png_to_jpeg.sh --dry-run  # preview changes without modifying files

DRY_RUN=0
if [ "${1:-}" = "--dry-run" ]; then
  DRY_RUN=1
fi

if [ ! -d "characters" ]; then
  echo "❌ Error: characters/ folder not found. Run this from the Aetherium/ root."
  exit 1
fi

# Pick an available converter
CONVERTER=""
if command -v magick >/dev/null 2>&1; then
  CONVERTER="magick"
elif command -v convert >/dev/null 2>&1; then
  CONVERTER="convert"
elif command -v sips >/dev/null 2>&1; then
  CONVERTER="sips"
elif command -v ffmpeg >/dev/null 2>&1; then
  CONVERTER="ffmpeg"
else
  echo "❌ Error: No image converter found. Install ImageMagick (magick/convert) or ffmpeg."
  exit 1
fi

convert_file() {
  local src="$1"
  local dst="$2"
  case "$CONVERTER" in
    magick)
      magick "$src" -background white -alpha remove -alpha off -quality 92 "$dst"
      ;;
    convert)
      convert "$src" -background white -alpha remove -alpha off -quality 92 "$dst"
      ;;
    sips)
      sips -s format jpeg -s formatOptions 92 "$src" --out "$dst" >/dev/null
      ;;
    ffmpeg)
      ffmpeg -loglevel error -y -i "$src" -q:v 2 "$dst"
      ;;
  esac
}

converted=0
skipped=0

while IFS= read -r -d '' src; do
  dst="${src%.*}.jpeg"

  if [ -e "$dst" ]; then
    echo "⚠️  Skipping (target already exists): $dst"
    skipped=$((skipped + 1))
    continue
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] $src -> $dst"
    converted=$((converted + 1))
  else
    convert_file "$src" "$dst"
    if [ -s "$dst" ]; then
      rm -- "$src"
      converted=$((converted + 1))
    else
      echo "❌ Failed to convert: $src"
      rm -f -- "$dst"
      exit 1
    fi
  fi
done < <(find characters -type f -iname "*.png" -print0 | sort -z -V)

if [ "$DRY_RUN" -eq 1 ]; then
  echo "🔎 Dry run complete: $converted PNGs would be converted to .jpeg ($skipped skipped) using $CONVERTER."
else
  echo "✅ Converted $converted PNGs to .jpeg ($skipped skipped) using $CONVERTER."
  echo "💡 Run 'bash generate_index.sh' next to refresh index.html."
fi
