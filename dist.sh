#!/bin/bash
set -e

VERSION=$(defaults read "$(pwd)/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "1.0.0")
APP="Claude Codex Usage.app"
DMG="Claude.Codex.Usage.v${VERSION}.dmg"
STAGING="/tmp/dmg_staging_$$"

# Build
bash build.sh

# Sign
echo "✍️  Signing..."
codesign --force --deep --sign - "$APP"

# Stage
rm -rf "$STAGING"
mkdir -p "$STAGING"
cp -r "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

# Create DMG
echo "💿 Creating DMG..."
rm -f "$DMG"
hdiutil create \
  -volname "Claude Codex Usage" \
  -srcfolder "$STAGING" \
  -ov -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG"

rm -rf "$STAGING"

echo "✅ Done: $DMG ($(du -sh "$DMG" | cut -f1))"
