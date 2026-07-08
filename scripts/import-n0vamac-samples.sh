#!/usr/bin/env bash
set -euo pipefail

ZIP_PATH="${1:-$HOME/Downloads/N0vaMac-main.zip}"
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Movies/N0vaMux Deck}"

if [[ ! -f "$ZIP_PATH" ]]; then
  echo "Missing N0vaMac zip: $ZIP_PATH" >&2
  echo "Usage: $0 /path/to/N0vaMac-main.zip" >&2
  exit 1
fi

mkdir -p "$WALLPAPER_DIR"

samples="$(unzip -Z1 "$ZIP_PATH" | grep -E '^N0vaMac-main/src/N0vaMac/Assets/Samples/.+\.(mp4|mov|m4v)$' || true)"

if [[ -z "$samples" ]]; then
  echo "No sample videos found in $ZIP_PATH" >&2
  exit 1
fi

count=0
while IFS= read -r sample; do
  [[ -z "$sample" ]] && continue
  unzip -j -o "$ZIP_PATH" "$sample" -d "$WALLPAPER_DIR" >/dev/null
  count=$((count + 1))
done <<< "$samples"

echo "Imported $count sample video(s) to $WALLPAPER_DIR"
