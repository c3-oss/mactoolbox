#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
if [[ $# == 0 ]]; then
    ./build.sh -configuration Release build
fi
source_app=${1:-build/Build/Products/Release/MacToolbox.app}
dest="/Applications/MacToolbox.app"
codesign --verify --deep --strict "$source_app"
[[ $(plutil -extract CFBundleIdentifier raw "$source_app/Contents/Info.plist") == dev.mactoolbox.images ]]
mkdir -p "/Applications"
if [[ -e "$dest" ]]; then
    [[ $(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist") == dev.mactoolbox.images ]]
    if pgrep -x MacToolbox >/dev/null; then
        osascript -e 'tell application id "dev.mactoolbox.images" to quit'
    fi
fi
stage=$(mktemp -d "/Applications/.mactoolbox.XXXXXX")
ditto "$source_app" "$stage/new.app"
codesign --verify --deep --strict "$stage/new.app"
if [[ -e "$dest" ]]; then
    mv "$dest" "$stage/previous.app"
fi
if ! mv "$stage/new.app" "$dest"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$dest"; fi
    exit 1
fi
rm -rf "$stage"
legacy="$HOME/Applications/MacToolbox.app"
if [[ -d "$legacy" && ! -L "$legacy" && ! "$legacy" -ef "$dest" ]] &&
    [[ $(plutil -extract CFBundleIdentifier raw "$legacy/Contents/Info.plist") == dev.mactoolbox.images ]]; then
    mkdir -p build
    ditto -c -k --keepParent "$legacy" "build/legacy-$(date +%s).zip"
    pluginkit -r "$legacy/Contents/PlugIns/TransformAction.appex" || true
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$legacy" || true
    rm -r "$legacy"
fi
scripts/registrations.sh
open -g "$dest"
