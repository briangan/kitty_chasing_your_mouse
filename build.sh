#!/bin/bash
# Builds "Kitty Chasing Your Mouse.app". Requires Xcode or the Command Line Tools (xcode-select --install).
set -e
cd "$(dirname "$0")"

NAME="Chasing Your Mouse"
APP="builds/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

swiftc -O -parse-as-library *.swift characters/*.swift -o "$APP/Contents/MacOS/ChasingYourMouse" -framework Cocoa

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Chasing Your Mouse</string>
  <key>CFBundleDisplayName</key><string>Chasing Your Mouse</string>
  <key>CFBundleIdentifier</key><string>com.aquabrium.chasingyourmouse</string>
  <key>CFBundleExecutable</key><string>ChasingYourMouse</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>3</string>
  <key>CFBundleShortVersionString</key><string>0.8</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

echo "Built $APP — launching…"
open "$APP"
