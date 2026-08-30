#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="N0vaMux Deck"
BUNDLE_ID="dev.torifo.n0vamux-deck"
CONFIGURATION="${CONFIGURATION:-release}"
# Stage the bundle inside .build rather than dist/. A second .app carrying our
# bundle id anywhere Spotlight indexes gets registered with LaunchServices and
# shows up as a duplicate "N0vaMux Deck" beside the installed app. Dot
# directories are skipped by that indexing, so the build output stays invisible
# to it; dist/ keeps only the packaged zip.
APP_DIR="$ROOT_DIR/.build/app/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
EXECUTABLE_NAME="n0vamux"
ICON_FILE="n0vamux-deck.icns"

cd "$ROOT_DIR"
swift build -c "$CONFIGURATION"

BUILD_BIN="$ROOT_DIR/.build/$CONFIGURATION/$EXECUTABLE_NAME"
if [[ ! -x "$BUILD_BIN" ]]; then
  echo "Missing built executable: $BUILD_BIN" >&2
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BUILD_BIN" "$MACOS_DIR/$EXECUTABLE_NAME"
chmod +x "$MACOS_DIR/$EXECUTABLE_NAME"
cp "$ROOT_DIR/assets/$ICON_FILE" "$RESOURCES_DIR/$ICON_FILE"

cat > "$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>$EXECUTABLE_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleIconFile</key>
  <string>$ICON_FILE</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

cat > "$RESOURCES_DIR/README.txt" <<README
N0vaMux Deck

This app bundle is generated from the SwiftPM executable.
Launch it directly for the menu bar wallpaper controller.
README

printf '%s\n' "$APP_DIR"
