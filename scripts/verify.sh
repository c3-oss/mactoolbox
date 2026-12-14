#!/bin/bash
set -eu
app=$1
ext="$app/Contents/PlugIns/TransformAction.appex"
codesign --verify --deep --strict --verbose=2 "$app"
for bundle in "$app" "$ext"; do
    plist="$bundle/Contents/Info.plist"
    archs=$(xcrun lipo -archs "$bundle/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$plist")")
    [[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]]
    for arch in arm64 x86_64; do
        if [[ $(codesign --display --arch "$arch" --entitlements - --xml "$bundle" |
            plutil -extract 'com\.apple\.security\.app-sandbox' raw -) != true ]]; then
            echo "Missing app sandbox entitlement in $bundle ($arch)" >&2
            exit 1
        fi
    done
    test -s "$bundle/Contents/Resources/$(plutil -extract CFBundleIconFile raw "$plist")"
    if [[ -n "${2:-}" ]]; then
        [[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$2" ]]
    fi
done
[[ $(plutil -extract CFBundleDisplayName raw "$ext/Contents/Info.plist") == 'MacToolbox Transform' ]]
test -s "$ext/Contents/Resources/Assets.car"
test -x "$app/Contents/Frameworks/Sparkle.framework/Sparkle"
[[ $(plutil -extract LSUIElement raw "$app/Contents/Info.plist") == true ]]
[[ $(plutil -extract SURequireSignedFeed raw "$app/Contents/Info.plist") == true ]]
[[ $(plutil -extract SUVerifyUpdateBeforeExtraction raw "$app/Contents/Info.plist") == true ]]
[[ $(plutil -extract NSExtension.NSExtensionPointIdentifier raw "$ext/Contents/Info.plist") == com.apple.services ]]
test -s "$app/Contents/Resources/Assets.car"
[[ $(plutil -extract NSExtension.NSExtensionAttributes.NSExtensionServiceFinderPreviewIconName raw "$ext/Contents/Info.plist") == FinderAction ]]
[[ $(plutil -extract SUFeedURL raw "$app/Contents/Info.plist") == https://raw.githubusercontent.com/c3-oss/mactoolbox/updates/appcast.xml ]]
test -s "$app/Contents/Resources/LICENSE"
test -s "$app/Contents/Resources/Sparkle-LICENSE.txt"
