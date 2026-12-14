#!/bin/bash
# Install or update on the signing Mac. Keep the prior release archive.
set -euo pipefail
cd "$(dirname "$0")"
dest="$HOME/Applications/MX Relay.app"
updating=false
if [[ ${1:-} == --update ]]; then
    [[ -d "$dest" && ! -L "$dest" ]] || { echo "Expected $dest"; exit 1; }
    [[ $(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist") == local.mxrelay.receiver ]] || exit 1
    updating=true
elif [[ $# != 0 || -e "$dest" || -e "/Applications/MX Relay.app" ]]; then
    echo "For an existing user installation, quit MX Relay and run ./install.sh --update." >&2
    exit 1
fi
check_stopped() {
    if "$updating" && pgrep -x MXRelay >/dev/null; then
        echo "Quit MX Relay from the MX menu before updating." >&2
        exit 1
    fi
}
check_stopped
if [[ -f MX-Relay-notarized.zip ]]; then
    backup=$(mktemp -d .local-release.XXXXXX)
    cp MX-Relay-notarized.zip "$backup/"
    echo "Saved previous ZIP in $backup"
fi
./build.sh
./release.sh
mkdir -p "$HOME/Applications"
stage=$(mktemp -d "$HOME/Applications/.mx-relay.XXXXXX")
trap 'rm -rf "$stage"' EXIT
ditto -x -k MX-Relay-notarized.zip "$stage"
app="$stage/MX Relay.app"
codesign --verify --deep --strict --all-architectures "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=2 "$app"
check_stopped
if "$updating"; then
    previous=$(mktemp -d "$HOME/Applications/.mx-relay-backup.XXXXXX")
    mv "$dest" "$previous/"
    echo "Previous app saved in $previous"
    if ! mv "$app" "$dest"; then
        mv "$previous/MX Relay.app" "$dest"
        exit 1
    fi
else
    mv "$app" "$dest"
fi
open "$dest"
echo "Opened $dest. Enable Accessibility and Launch at Login from the MX menu."
