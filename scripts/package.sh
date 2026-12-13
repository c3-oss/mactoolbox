#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
app=build/Build/Products/Release/MacToolbox.app
version=${1:-$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
scripts/verify.sh "$app" "$version"
mkdir -p build/dist
dmg="MacToolbox-$version-universal.dmg"
tmp=$(mktemp -d "$PWD/build/dmg.XXXXXX")
cleanup() {
    if [[ -e "$tmp/mounted/MacToolbox.app" ]]; then hdiutil detach "$tmp/mounted" || return 1; fi
    rm -rf "$tmp"
}
trap cleanup EXIT
mkdir "$tmp/root" "$tmp/mounted"
ditto "$app" "$tmp/root/MacToolbox.app"
ln -s /Applications "$tmp/root/Applications"
hdiutil create -volname MacToolbox -srcfolder "$tmp/root" -fs HFS+ -format UDZO "$tmp/$dmg"
hdiutil verify "$tmp/$dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$tmp/mounted" "$tmp/$dmg"
scripts/verify.sh "$tmp/mounted/MacToolbox.app" "$version"
[[ $(readlink "$tmp/mounted/Applications") == /Applications ]]
hdiutil detach "$tmp/mounted"
mv "$tmp/$dmg" build/dist/
(cd build/dist && shasum -a 256 "$dmg" > checksums.txt && shasum -a 256 -c checksums.txt)
