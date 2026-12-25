#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/Ukelele Oefenkamer.app"
res="$app/Contents/Resources"
mkdir -p "$res" "$app/Contents/MacOS" build
cp index.html songs.js logo.png LICENSE "$res/"
sips -s format icns logo.png --out "$res/UkeleleOefenkamer.icns" >/dev/null
for arch in arm64 x86_64; do
  swiftc -target "$arch-apple-macosx13.0" -module-cache-path "$work/modules" -O macos/main.swift -o "$work/$arch"
done
lipo -create "$work/arm64" "$work/x86_64" -output "$app/Contents/MacOS/UkeleleOefenkamer"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>UkeleleOefenkamer</string>
<key>CFBundleIdentifier</key><string>io.github.rpg86x.UkeleleOefenkamer</string>
<key>CFBundleName</key><string>Ukelele Oefenkamer</string>
<key>CFBundleIconFile</key><string>UkeleleOefenkamer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.4</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
ditto "$app" "build/Ukelele Oefenkamer.app"
codesign --verify "build/Ukelele Oefenkamer.app"
