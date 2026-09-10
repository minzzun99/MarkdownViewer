#!/bin/bash
# Build Markpad, inject the app icon, and (for Release) produce Markpad.zip.
# Usage: scripts/build.sh [Debug|Release]
set -euo pipefail

CONFIG="${1:-Release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "▶ Building ($CONFIG)…"
xcodebuild -project Markpad.xcodeproj -scheme Markpad -configuration "$CONFIG" build >/dev/null

APP="$(find "$HOME/Library/Developer/Xcode/DerivedData/Markpad-"*/Build/Products/"$CONFIG" -maxdepth 1 -name 'Markpad.app' | head -1)"
echo "▶ App: $APP"

echo "▶ Generating icon…"
TMP="$(mktemp -d)"
swift scripts/gen-icon.swift "$TMP" >/dev/null
ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
cp "$TMP/icon_16.png"   "$ICONSET/icon_16x16.png"
cp "$TMP/icon_32.png"   "$ICONSET/icon_16x16@2x.png"
cp "$TMP/icon_32.png"   "$ICONSET/icon_32x32.png"
cp "$TMP/icon_64.png"   "$ICONSET/icon_32x32@2x.png"
cp "$TMP/icon_128.png"  "$ICONSET/icon_128x128.png"
cp "$TMP/icon_256.png"  "$ICONSET/icon_128x128@2x.png"
cp "$TMP/icon_256.png"  "$ICONSET/icon_256x256.png"
cp "$TMP/icon_512.png"  "$ICONSET/icon_256x256@2x.png"
cp "$TMP/icon_512.png"  "$ICONSET/icon_512x512.png"
cp "$TMP/icon_1024.png" "$ICONSET/icon_512x512@2x.png"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$APP/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP/Contents/Info.plist"
rm -rf "$TMP"

if [ "$CONFIG" = "Release" ]; then
  echo "▶ Zipping…"
  xattr -cr "$APP"
  rm -f "$ROOT/Markpad.zip"
  ditto -c -k --sequesterRsrc --keepParent "$APP" "$ROOT/Markpad.zip"
  echo "▶ $ROOT/Markpad.zip ($(du -h "$ROOT/Markpad.zip" | cut -f1))"
fi

echo "✓ Done: $APP"
