#!/usr/bin/env bash
set -euo pipefail

# Publishes a GitHub release with the packaged app attached, so users can
# download and run it without cloning. Requires the `gh` CLI (authenticated).
#
# Usage: scripts/release.sh v0.1.0 ["Release notes..."]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TAG="${1:-}"
NOTES="${2:-}"

if [[ -z "$TAG" ]]; then
  echo "Usage: scripts/release.sh <tag> [notes]" >&2
  echo "Example: scripts/release.sh v0.1.0" >&2
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "gh CLI not found. Install it: https://cli.github.com" >&2
  exit 1
fi

ZIP_PATH="$("$ROOT_DIR/scripts/package-app.sh" | tail -n 1)"
echo "Packaged: $ZIP_PATH"

if [[ -z "$NOTES" ]]; then
  NOTES=$(cat <<EOF
N0vaMux Deck $TAG

Download \`N0vaMux Deck.zip\`, unzip, and move the app to Applications.

The app is not notarized, so the first launch needs a Gatekeeper bypass:
right-click the app → Open → Open, or run:

    xattr -dr com.apple.quarantine "/Applications/N0vaMux Deck.app"
EOF
)
fi

gh release create "$TAG" "$ZIP_PATH" \
  --repo torifo/n0vamux-deck \
  --title "N0vaMux Deck $TAG" \
  --notes "$NOTES"
