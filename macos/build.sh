#!/bin/bash
# Builds "Fluid Net.app" and "Fluid Net.dmg" from ../index.html
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(cd .. && pwd)"
BUILD="$ROOT/build"
APP="$BUILD/Fluid Net.app"
rm -rf "$BUILD"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Universal binary (Apple Silicon + Intel)
swiftc -O -target arm64-apple-macos12 main.swift -o "$BUILD/fn-arm64"
swiftc -O -target x86_64-apple-macos12 main.swift -o "$BUILD/fn-x86_64"
lipo -create "$BUILD/fn-arm64" "$BUILD/fn-x86_64" -output "$APP/Contents/MacOS/FluidNet"
rm "$BUILD"/fn-*

cp "$ROOT/index.html" "$APP/Contents/Resources/index.html"

# Icon
python3 make_icon.py "$BUILD/icon.png"
ICONSET="$BUILD/AppIcon.iconset"; mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$BUILD/icon.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  d=$((s*2)); sips -z $d $d "$BUILD/icon.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET" "$BUILD/icon.png"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Fluid Net</string>
  <key>CFBundleDisplayName</key><string>Fluid Net</string>
  <key>CFBundleIdentifier</key><string>local.fluidnet.app</string>
  <key>CFBundleExecutable</key><string>FluidNet</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST

# Ad-hoc signature (required on Apple Silicon)
codesign --force --deep --sign - "$APP"

# DMG with drag-to-Applications layout
STAGE="$BUILD/dmg"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Fluid Net" -srcfolder "$STAGE" -ov -format UDZO "$ROOT/Fluid Net.dmg" >/dev/null
rm -rf "$STAGE"
echo "OK: $ROOT/Fluid Net.dmg"
