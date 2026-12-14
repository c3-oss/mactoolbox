#!/bin/bash
set -euo pipefail
version=${GITHUB_REF_NAME#v}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
args=(-configuration Release MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$((GITHUB_RUN_NUMBER + 1))")
case "$MACOS_SIGNING_MODE" in
    development)
        ./build.sh "${args[@]}" build
        scripts/package.sh "$version"
        exit 0 ;;
    developer-id) ;;
    *) echo "Unknown signing mode" >&2; exit 1 ;;
esac

: "${APPLE_CERTIFICATE_P12_BASE64:?}" "${APPLE_CERTIFICATE_PASSWORD:?}" "${APPLE_TEAM_ID:?}"
: "${APPLE_API_KEY_ID:?}" "${APPLE_API_ISSUER_ID:?}" "${APPLE_API_PRIVATE_KEY_BASE64:?}"
./build.sh "${args[@]}" ENABLE_HARDENED_RUNTIME=YES CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO build
umask 077
dir=$(mktemp -d)
chain="$dir/signing.keychain-db"
cleanup() {
    security delete-keychain "$chain" || true
    rm -rf "$dir"
}
trap cleanup EXIT
pass=$(openssl rand -hex 32)
security create-keychain -p "$pass" "$chain"
security unlock-keychain -p "$pass" "$chain"
printf '%s' "$APPLE_CERTIFICATE_P12_BASE64" | base64 -D > "$dir/signing.p12"
security import "$dir/signing.p12" -k "$chain" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$pass" "$chain" >/dev/null
identity=$(security find-identity -v -p codesigning "$chain" | awk -v team="($APPLE_TEAM_ID)" '/Developer ID Application:/ && index($0,team) {print $2}')
[[ "$identity" =~ ^[0-9A-Fa-f]{40}$ ]]
app=build/Build/Products/Release/MacToolbox.app
sparkle="$app/Contents/Frameworks/Sparkle.framework"
nested="$sparkle/Versions/B"
sign=(codesign --force --timestamp --keychain "$chain" --sign "$identity")
for bundle in "$nested"/XPCServices/*.xpc "$nested/Autoupdate" "$nested/Updater.app" "$sparkle" \
    "$app/Contents/PlugIns/TransformAction.appex" "$app"; do
    "${sign[@]}" --options runtime --preserve-metadata=entitlements "$bundle"
done
scripts/package.sh "$version"
dmg="build/dist/MacToolbox-$version-universal.dmg"
"${sign[@]}" "$dmg"
key="$dir/AuthKey_$APPLE_API_KEY_ID.p8"
printf '%s' "$APPLE_API_PRIVATE_KEY_BASE64" | base64 -D > "$key"
xcrun notarytool submit "$dmg" --key "$key" --key-id "$APPLE_API_KEY_ID" --issuer "$APPLE_API_ISSUER_ID" \
    --output-format json > "$dir/submission.json"
id=$(plutil -extract id raw "$dir/submission.json")
[[ "$id" =~ ^[a-fA-F0-9-]{36}$ ]]
digest=$(shasum -a 256 "$dmg" | awk '{print $1}')
jq -n --arg id "$id" --arg digest "$digest" '{id:$id, sha256:$digest}' > build/dist/request.json
