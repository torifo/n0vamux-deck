#!/usr/bin/env bash
set -euo pipefail

# Builds the .app and packages it into a distributable zip under dist/, so it
# can be shared and run without cloning the repo. Prints the zip path.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="N0vaMux Deck"
DIST_DIR="$ROOT_DIR/dist"
ZIP_PATH="$DIST_DIR/$APP_NAME.zip"

APP_PATH="$("$ROOT_DIR/scripts/build-app.sh" | tail -n 1)"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Missing built app: $APP_PATH" >&2
  exit 1
fi

mkdir -p "$DIST_DIR"
rm -f "$ZIP_PATH"
# ditto keeps the bundle structure macOS expects (better than plain zip).
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_PATH"

printf '%s\n' "$ZIP_PATH"
