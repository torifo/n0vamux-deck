#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"
APP_PATH="$($ROOT_DIR/scripts/build-app.sh | tail -n 1)"
APP_NAME="$(basename "$APP_PATH")"
TARGET_PATH="$INSTALL_DIR/$APP_NAME"

mkdir -p "$INSTALL_DIR"
rm -rf "$TARGET_PATH"
cp -R "$APP_PATH" "$TARGET_PATH"

printf 'Installed %s\n' "$TARGET_PATH"
