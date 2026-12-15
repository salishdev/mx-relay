#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app='MX Relay.app'
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MXRelay</string>
<key>CFBundleIdentifier</key><string>local.mxrelay.receiver</string>
<key>CFBundleName</key><string>MX Relay</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleShortVersionString</key><string>0.3.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
swiftc -module-cache-path "$tmp/modules" App/Bindings.swift App/Input.swift App/Routing.swift Tests/main.swift -o "$tmp/wheel-tests"
"$tmp/wheel-tests"
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macosx13.0" -module-cache-path "$tmp/modules" App/*.swift -o "$tmp/$arch"
done
lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$app/Contents/MacOS/MXRelay"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
"$app/Contents/MacOS/MXRelay" --test
ditto -c -k --keepParent "$app" MX-Relay.zip
