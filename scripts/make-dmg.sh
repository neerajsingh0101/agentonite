#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_VERSION="${APP_VERSION:-0.1}"
APP_BUILD="${APP_BUILD:-$APP_VERSION}"
DMG_NAME="${DMG_NAME:-agentonite-macos.dmg}"
STAGING_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$STAGING_DIR"
}
trap cleanup EXIT

APP_VERSION="$APP_VERSION" APP_BUILD="$APP_BUILD" scripts/make-app.sh

cp -R agentonite.app "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
rm -f "$DMG_NAME"

hdiutil create \
  -volname "agentonite" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_NAME"
