#!/bin/sh
# Builds a mod zip from the repo, with no file edited by hand (2.1.8 Mods Menu settings).
#   scripts/package.sh dev <tag>   test build: BUILD_TAG=<tag>, test descriptor (Test rows), -> dist/mo-yuan-sanguine-<version>+<tag>-dev.zip
#   scripts/package.sh release     release build: BUILD_TAG empty, release descriptor   -> dist/mo-yuan-sanguine-<version>.zip
# Never packs *.config.json (written by the mod and the menu) or save backups (*.bak).
# shortcut: uses GNU sed -i and zip (Linux, CI); on macOS install GNU sed first.
set -eu
kind=${1:-}
tag=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)
main=Scripts/main.lua
version=$(sed -n 's/^local VERSION = "\(.*\)".*/\1/p' "$root/Mods/MoYuanSanguine/$main")
case $kind in
  dev)
    [ -n "$tag" ] || { echo "usage: scripts/package.sh dev <tag>" >&2; exit 2; }
    out="mo-yuan-sanguine-$version+$tag-dev.zip" ;;
  release)
    tag=""
    out="mo-yuan-sanguine-$version.zip" ;;
  *) echo "usage: scripts/package.sh dev <tag> | release" >&2; exit 2 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r "$root/Mods/MoYuanSanguine" "$tmp/"
m="$tmp/MoYuanSanguine"
rm -f "$m"/*.config.json "$m"/backups/*.bak
[ "$kind" = dev ] && cp "$root/dev/MoYuanSanguine.modsmenu.test.json" "$m/MoYuanSanguine.modsmenu.json"
sed -i "s/^local BUILD_TAG = \"[^\"]*\"/local BUILD_TAG = \"$tag\"/" "$m/$main"
grep -q "^local BUILD_TAG = \"$tag\"" "$m/$main" || { echo "BUILD_TAG not set in $main" >&2; exit 1; }
mkdir -p "$root/dist"
rm -f "$root/dist/$out"
(cd "$tmp" && zip -qr -X "$root/dist/$out" MoYuanSanguine)
echo "$root/dist/$out"
