#!/bin/bash
set -euo pipefail
[[ "$RELEASE_TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
version=${RELEASE_TAG#v}
request=$(gh release view "$RELEASE_TAG" --json isDraft,body --jq 'select(.isDraft) | .body')
id=$(jq -er .id <<<"$request")
digest=$(jq -er .sha256 <<<"$request")
[[ "$id" =~ ^[a-fA-F0-9-]{36}$ && "$digest" =~ ^[a-f0-9]{64}$ ]]
umask 077
dir=$(mktemp -d)
cleanup() {
    if [[ -d "$dir/mount/MacToolbox.app" ]]; then hdiutil detach "$dir/mount" || return 1; fi
    rm -rf "$dir"
}
trap cleanup EXIT
key="$dir/AuthKey_$APPLE_API_KEY_ID.p8"
printf '%s' "$APPLE_API_PRIVATE_KEY_BASE64" | base64 -D > "$key"
status=$(xcrun notarytool info "$id" --key "$key" --key-id "$APPLE_API_KEY_ID" \
    --issuer "$APPLE_API_ISSUER_ID" --output-format json | jq -er .status)
echo "$RELEASE_TAG notarization: $status"
case "$status" in
    'In Progress') echo "Apple is still processing this upload. The scheduled workflow will check again." >> "$GITHUB_STEP_SUMMARY"; exit 0 ;;
    Accepted) ;;
    *) echo "Review submission $id before publishing." >&2; exit 1 ;;
esac
mkdir -p build/dist "$dir/mount"
dmg="build/dist/MacToolbox-$version-universal.dmg"
gh release download "$RELEASE_TAG" -p "$(basename "$dmg")" -D build/dist
codesign --verify --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$APPLE_TEAM_ID\"" "$dmg"
printf '%s  %s\n' "$digest" "$dmg" | shasum -a 256 -c -
xcrun stapler staple "$dmg"
xcrun stapler validate "$dmg"
spctl --assess --type open --context context:primary-signature "$dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$dir/mount" "$dmg"
app="$dir/mount/MacToolbox.app"
scripts/verify.sh "$app" "$version"
[[ $(readlink "$dir/mount/Applications") == /Applications ]]
[[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == dev.mactoolbox.images ]]
key_in_app=$(plutil -extract SUPublicEDKey raw "$app/Contents/Info.plist")
[[ "$key_in_app" == "$(plutil -extract SUPublicEDKey raw MacToolbox/Info.plist)" ]]
spctl --assess --type execute "$app"
cp "$app/Contents/Info.plist" build/dist/Info.plist
hdiutil detach "$dir/mount"
(cd build/dist && shasum -a 256 "$(basename "$dmg")" > checksums.txt && shasum -a 256 -c checksums.txt)
echo 'accepted=true' >> "$GITHUB_OUTPUT"
