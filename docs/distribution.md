# Distribution

Write the changes users will see in `docs/releases/vX.Y.Z.md`. Run `scripts/check-release-notes.sh vX.Y.Z` before tagging. The release body comes directly from that file.

Tag a passing commit on `master` with a new semantic version. The Release workflow reruns CI, builds both architectures, and mounts the drag-and-drop DMG to check the app and Applications shortcut. The release workflow run number plus one is the Sparkle build number. Keep it increasing.

## Development

The default mode publishes a development prerelease. The host uses ad hoc signing without hardened runtime so macOS can load the embedded Sparkle framework. Gatekeeper may block the download. This build is for testing.

## Sparkle

Keep the EdDSA private key in the Actions secret `SPARKLE_PRIVATE_KEY` and a secure backup. It must match `SUPublicEDKey` in the app. The workflow signs the final DMG and appcast, attaches both to the release with SHA-256 checksums, then updates `appcast.xml` on the public `updates` branch. Treat the feed as a signed binary file. Never edit it in place. If publication fails, inspect drafts and the current feed before retrying.

Sparkle reads the signed public feed and downloads the DMG directly from GitHub Releases. Image processing needs no network access. Both distribution modes share this feed. After switching to production, keep development experiments off the release tags.

## Developer ID

The release workflow uses these repository secrets.

- `APPLE_CERTIFICATE_P12_BASE64` contains a base64-encoded Developer ID Application identity including its private key. Set `APPLE_CERTIFICATE_PASSWORD` and `APPLE_TEAM_ID`.
- `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`, and `APPLE_API_PRIVATE_KEY_BASE64` identify an App Store Connect team API key authorized for notarization. Encode the entire P8 file.

Set the Actions variable `MACOS_SIGNING_MODE` to `developer-id` before tagging. This mode requires all credentials. It enables hardened runtime, signs Sparkle helpers and app bundles inside out, signs and notarizes the DMG, staples and validates the ticket, and assesses Gatekeeper before publishing a regular release. Confirm installation and updates on a clean Mac before wider distribution.

## Notarization status

Developer ID releases keep the submitted DMG in a draft until Apple accepts it. The draft description holds the submission ID and SHA-256 digest. Finalize notarization checks immediately and every 30 minutes while a draft is pending. You can also run that workflow manually.

An in-progress submission keeps its original disk image. An invalid submission requires review in the Apple notary log. After acceptance, the workflow verifies the digest and team, staples the ticket, checks Gatekeeper, and signs the final update.

## Homebrew

After publishing a stable release, **Update Homebrew** starts the [tap workflow](https://github.com/c3-oss/homebrew-mactoolbox/actions/workflows/update.yml) and waits for its result. The tap verifies the DMG against `checksums.txt` before committing the version and SHA-256. It also checks hourly for missed updates.

Set `HOMEBREW_TAP_TOKEN` in MacToolbox Actions secrets to a fine-grained token scoped to `c3-oss/homebrew-mactoolbox` with **Actions → Read and write**. To retry after replacing an expired token, run **Update Homebrew** on `master`. The existing release stays published.
