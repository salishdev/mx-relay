#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
profile=apple-developer-store-credentials
ids='Developer ID Application: Astere Software LLC (WW59U84Z7X)'
if ! security find-identity -v -p codesigning | grep -F "$ids" >/dev/null; then
  echo "Required Astere Software LLC signing identity unavailable" >&2
  exit 1
fi
xcrun notarytool history --keychain-profile "$profile" >/dev/null
echo "Signing with $ids"
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
app="$dir/MX Relay.app"
ditto "MX Relay.app" "$app"
codesign --force --sign "$ids" --options runtime --timestamp "$app"
codesign --verify --deep --strict --all-architectures "$app"
"$app/Contents/MacOS/MXRelay" --test
ditto -c -k --keepParent "$app" "$dir/upload.zip"
result=$(mktemp "$PWD/submission.XXXXXX")
xcrun notarytool submit "$dir/upload.zip" --keychain-profile "$profile" --wait --output-format json > "$result" || { cat "$result"; exit 1; }
cat "$result"
if [[ $(plutil -extract status raw "$result") != Accepted ]]; then
  xcrun notarytool log "$(plutil -extract id raw "$result")" --keychain-profile "$profile"
  exit 1
fi
xcrun stapler staple "$app"
xcrun stapler validate "$app"
codesign --verify --deep --strict --all-architectures "$app"
spctl --assess --type execute --verbose=2 "$app"
ditto -c -k --keepParent "$app" "$dir/MX-Relay-notarized.zip"
mv "$dir/MX-Relay-notarized.zip" .
shasum -a 256 MX-Relay-notarized.zip
