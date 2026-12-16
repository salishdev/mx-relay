#!/bin/bash
# Publish the notarized ZIP from ./release.sh as a GitHub release, then point
# the Homebrew cask (salishdev/homebrew-tap, Casks/mx-relay.rb) at it.
#   ./publish.sh NOTES.md            release + cask
#   ./publish.sh --cask-only         cask only, for a release made by hand
#   ./publish.sh --dry-run NOTES.md  show the cask change, publish nothing
set -euo pipefail
cd "$(dirname "$0")"
repo=salishdev/mx-relay
tap=salishdev/homebrew-tap
cask=Casks/mx-relay.rb
zip=MX-Relay-notarized.zip

dry=false cask_only=false notes=
for arg; do
  case $arg in
    --dry-run) dry=true ;;
    --cask-only) cask_only=true ;;
    -*) echo "Unknown option $arg" >&2; exit 2 ;;
    *) notes=$arg ;;
  esac
done
"$cask_only" || [[ -f $notes ]] || { echo "Usage: ./publish.sh [--dry-run] NOTES.md | --cask-only" >&2; exit 2; }

# Rewrite version and sha256 in a cask file on stdin.
bump_cask() {
  sed -E -e "s/^(  version )\"[^\"]*\"/\1\"$1\"/" -e "s/^(  sha256 )\"[^\"]*\"/\1\"$2\"/"
}

[[ -f $zip ]] || { echo "No $zip; run ./build.sh and ./release.sh first" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
ditto -x -k "$zip" "$work/unzipped"
version=$(plutil -extract CFBundleShortVersionString raw "$work/unzipped/MX Relay.app/Contents/Info.plist")
xcrun stapler validate "$work/unzipped/MX Relay.app" >/dev/null
sha=$(shasum -a 256 "$zip" | cut -d' ' -f1)
tag=v$version
echo "MX Relay $version, sha256 $sha"

if ! "$cask_only"; then
  if gh release view "$tag" -R "$repo" >/dev/null 2>&1; then
    echo "Release $tag exists. Bump CFBundleShortVersionString in build.sh, or use --cask-only." >&2
    exit 1
  fi
  [[ -z $(git status --porcelain --untracked-files=no) ]] || { echo "Commit your changes first" >&2; exit 1; }
  git fetch -q origin main
  head=$(git rev-parse HEAD)
  git merge-base --is-ancestor "$head" origin/main || { echo "Push HEAD to origin/main first" >&2; exit 1; }
fi

gh repo clone "$tap" "$work/tap" -- -q
current=$(sed -nE 's/^  version "([^"]*)"/\1/p' "$work/tap/$cask")
if [[ $current != "$version" && $(printf '%s\n' "$current" "$version" | sort -V | tail -1) != "$version" ]]; then
  echo "$zip is $version, older than the cask's $current. Rebuild with ./build.sh and ./release.sh." >&2
  exit 1
fi
bump_cask "$version" "$sha" < "$work/tap/$cask" > "$work/cask.rb"
grep -qx "  version \"$version\"" "$work/cask.rb" && grep -qx "  sha256 \"$sha\"" "$work/cask.rb" \
  || { echo "Could not rewrite $cask" >&2; exit 1; }
mv "$work/cask.rb" "$work/tap/$cask"
git -C "$work/tap" --no-pager diff
if "$dry"; then echo "Dry run: nothing published."; exit 0; fi

if ! "$cask_only"; then
  gh release create "$tag" "$zip" -R "$repo" --target "$head" --title "MX Relay $version" --notes-file "$notes"
fi
if git -C "$work/tap" diff --quiet; then
  echo "Cask already at $version."
else
  git -C "$work/tap" commit -qam "mx-relay $version"
  git -C "$work/tap" push -q origin HEAD
  echo "Cask updated. Run brew upgrade --cask mx-relay on each Mac."
fi
