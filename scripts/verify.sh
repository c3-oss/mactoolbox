#!/bin/bash
set -eu
app=$1
ext="$app/Contents/PlugIns/TransformAction.appex"
codesign --verify --deep --strict --verbose=2 "$app"
for bundle in "$app" "$ext"; do
    plist="$bundle/Contents/Info.plist"
    archs=$(xcrun lipo -archs "$bundle/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$plist")")
    [[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]]
    test -s "$bundle/Contents/Resources/$(plutil -extract CFBundleIconFile raw "$plist")"
    if [[ -n "${2:-}" ]]; then
        [[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$2" ]]
    fi
done
[[ $(plutil -extract CFBundleDisplayName raw "$ext/Contents/Info.plist") == 'MacToolbox Transform' ]]
test -s "$ext/Contents/Resources/Assets.car"
