#!/bin/bash
set -e

APP="Claude Codex Usage.app"

echo "🔨 Building..."
swift build -c release 2>&1

echo "📦 Bundling..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
cp .build/release/ClaudeCodexUsage "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
cp Sources/Resources/AppIcon.icns "$APP/Contents/Resources/"

echo "✅ Done: $APP"
echo "   Run with: open \"$APP\""
