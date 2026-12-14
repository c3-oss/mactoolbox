#!/bin/bash
set -euo pipefail
: "${SPARKLE_PRIVATE_KEY:?}"
tag=${RELEASE_TAG:-$GITHUB_REF_NAME}
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
version=${tag#v}
plist=${RELEASE_PLIST:-build/Build/Products/Release/MacToolbox.app/Contents/Info.plist}
build=$(plutil -extract CFBundleVersion raw "$plist")
sign() {
    printf '%s' "$SPARKLE_PRIVATE_KEY" | build/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update --ed-key-file - "$@"
}
dmg="build/dist/MacToolbox-$version-universal.dmg"
sig=$(sign -p "$dmg")
sign --verify "$dmg" "$sig"
if [[ "$MACOS_SIGNING_MODE" == development ]]; then
    gh release create "$tag" "$dmg" build/dist/checksums.txt --verify-tag --draft --prerelease \
        --title "MacToolbox $tag" --notes "Development build with ad hoc signing. Gatekeeper may block this download."
else
    [[ $(gh release view "$tag" --json isDraft --jq .isDraft) == true ]]
fi
url="https://github.com/$GITHUB_REPOSITORY/releases/download/$tag/$(basename "$dmg")"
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
xcrun swift scripts/check-update.swift "$plist" "$feed" "$dmg"
if [[ "$MACOS_SIGNING_MODE" == developer-id ]]; then
    gh release upload "$tag" "$dmg" build/dist/checksums.txt "$feed" --clobber
else
    gh release upload "$tag" "$feed" --clobber
fi
repo="repos/$GITHUB_REPOSITORY"
if ! gh api "$repo/git/ref/heads/updates" --silent 2>/dev/null; then
    gh api "$repo/git/refs" -f ref=refs/heads/updates -f sha="$(git rev-parse HEAD)" --silent
fi
args=(-f branch=updates -f message="chore(updates): publish $tag" -f content="$(base64 < "$feed" | tr -d '\n')")
if sha=$(gh api "$repo/contents/appcast.xml?ref=updates" --jq .sha 2>/dev/null); then
    args+=(-f sha="$sha")
fi
if [[ "$MACOS_SIGNING_MODE" == developer-id ]]; then
    { printf 'Signed with Developer ID and notarized by Apple.\n\n'; cat docs/release-notes.md; } > build/dist/notes.md
    gh release edit "$tag" --draft=false --title "MacToolbox $tag" --notes-file build/dist/notes.md
else
    gh release edit "$tag" --draft=false
fi
gh api -X PUT "$repo/contents/appcast.xml" "${args[@]}" --silent
