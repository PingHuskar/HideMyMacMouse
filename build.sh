#!/bin/bash
# Builds "build/HideMyMacMouse.app". Pass --install to copy it to /Applications.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/HideMyMacMouse.app"

if swift build -c release --arch arm64 --arch x86_64; then
  BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/HideMyMacMouse"   # universal
else
  echo "Universal build failed; building for this Mac only."
  swift build -c release
  BIN="$(swift build -c release --show-bin-path)/HideMyMacMouse"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/HideMyMacMouse"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# App icon
ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"
swift scripts/make_icon.swift "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

codesign --force --deep --sign - "$APP"
echo "Built: $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x HideMyMacMouse 2>/dev/null || true
  rm -rf "/Applications/HideMyMacMouse.app"
  cp -R "$APP" /Applications/
  echo "Installed to /Applications/HideMyMacMouse.app"
fi
