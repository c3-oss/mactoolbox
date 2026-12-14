#!/bin/bash
set -euo pipefail
: "${SPARKLE_PRIVATE_KEY:?}"
version=${GITHUB_REF_NAME#v}
build=$(plutil -extract CFBundleVersion raw build/Build/Products/Release/MacToolbox.app/Contents/Info.plist)
sign() {
    printf '%s' "$SPARKLE_PRIVATE_KEY" | build/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update --ed-key-file - "$@"
}
dmg="build/dist/MacToolbox-$version-universal.dmg"
sig=$(sign -p "$dmg")
sign --verify "$dmg" "$sig"
options=(--verify-tag --draft --generate-notes --title "MacToolbox $GITHUB_REF_NAME")
if [[ "$MACOS_SIGNING_MODE" == development ]]; then
    options+=(--prerelease)
    notice="Development build with ad hoc signing. Gatekeeper may block this download."
else
    notice="Signed with Developer ID and notarized by Apple."
fi
options+=(--notes "$(printf '%s\n\n' "$notice"; cat docs/release-notes.md)")
gh release create "$GITHUB_REF_NAME" "$dmg" build/dist/checksums.txt "${options[@]}"
url=$(gh release view "$GITHUB_REF_NAME" --json assets --jq '.assets[] | select(.name|endswith(".dmg")) | .apiUrl')
[[ "$url" == "https://api.github.com/repos/$GITHUB_REPOSITORY/releases/assets/"* ]]
feed=build/dist/appcast.xml
cat > "$feed" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel>
<title>MacToolbox</title>
<sparkle:bundleIdentifier>dev.mactoolbox.images</sparkle:bundleIdentifier>
<item>
<title>MacToolbox $version ($MACOS_SIGNING_MODE)</title>
<pubDate>$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')</pubDate>
<sparkle:version>$build</sparkle:version>
<sparkle:shortVersionString>$version</sparkle:shortVersionString>
<sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
<enclosure url="$url" length="$(stat -f%z "$dmg")" type="application/octet-stream" sparkle:edSignature="$sig"/>
</item>
</channel>
</rss>
XML
sign "$feed"
sign --verify "$feed"
xcrun swift scripts/check-update.swift build/Build/Products/Release/MacToolbox.app/Contents/Info.plist "$feed" "$dmg"
gh release upload "$GITHUB_REF_NAME" "$feed"
repo="repos/$GITHUB_REPOSITORY"
if ! gh api "$repo/git/ref/heads/updates" --silent 2>/dev/null; then
    gh api "$repo/git/refs" -f ref=refs/heads/updates -f sha="$(git rev-parse HEAD)" --silent
fi
args=(-f branch=updates -f message="Publish $GITHUB_REF_NAME" -f content="$(base64 < "$feed" | tr -d '\n')")
if sha=$(gh api "$repo/contents/appcast.xml?ref=updates" --jq .sha 2>/dev/null); then
    args+=(-f sha="$sha")
fi
gh release edit "$GITHUB_REF_NAME" --draft=false
gh api -X PUT "$repo/contents/appcast.xml" "${args[@]}" --silent
