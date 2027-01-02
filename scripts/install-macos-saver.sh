#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DIR="$(mktemp -d /tmp/StarfieldSaver-build.XXXXXX)"
trap 'rm -rf "$DERIVED_DIR"' EXIT

echo "Building StarfieldSaver.saver (Release)..."
xcodebuild \
  -project "$ROOT_DIR/StarfieldTV.xcodeproj" \
  -scheme StarfieldSaver \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath "$DERIVED_DIR" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  build \
  -quiet

BUILT_SAVER="$DERIVED_DIR/Build/Products/Release/StarfieldSaver.saver"
if [[ ! -d "$BUILT_SAVER" ]]; then
  echo "Error: StarfieldSaver.saver was not produced at $BUILT_SAVER" >&2
  exit 1
fi

DEST_DIR="$HOME/Library/Screen Savers"
mkdir -p "$DEST_DIR"
rm -rf "$DEST_DIR/StarfieldSaver.saver"
cp -R "$BUILT_SAVER" "$DEST_DIR/StarfieldSaver.saver"

echo "Installed to: $DEST_DIR/StarfieldSaver.saver"
echo "Open System Settings > Screen Saver and select Starfield."
