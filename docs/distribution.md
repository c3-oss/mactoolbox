# Distribution

Tag a green main commit with a new semantic version. The Release workflow reruns CI, builds both architectures, and mounts the drag-and-drop DMG to check the app and Applications shortcut. The release workflow run number plus one is the Sparkle build number. Keep it increasing.

## Development

The default mode publishes a private development prerelease. The host uses ad hoc signing without hardened runtime so macOS can load the embedded Sparkle framework. Gatekeeper may block the download. This build is for testing.

## Sparkle

Keep the EdDSA private key in the Actions secret `SPARKLE_PRIVATE_KEY` and a secure backup. It must match `SUPublicEDKey` in the app. The workflow signs the final DMG and appcast, attaches both to the release with SHA-256 checksums, then updates `appcast.xml` on the private `updates` branch. Treat the feed as a signed binary file. Never edit it in place. If publication fails, inspect drafts and the current feed before retrying.

The app reads GitHub content through its API and requests the DMG through the release asset API. Each tester supplies their own read-only token through Update Access. Never ship a repository token. Image processing needs no network access. Both distribution modes share this feed. After switching to production, keep development experiments off the release tags.

## Developer ID

Once enrollment is active, add these Actions secrets.

- `APPLE_CERTIFICATE_P12_BASE64` contains a base64-encoded Developer ID Application identity including its private key. Set `APPLE_CERTIFICATE_PASSWORD` and `APPLE_TEAM_ID`.
- `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`, and `APPLE_API_PRIVATE_KEY_BASE64` identify an App Store Connect team API key authorized for notarization. Encode the entire P8 file.

Set the Actions variable `MACOS_SIGNING_MODE` to `developer-id` before tagging. This mode requires all credentials. It enables hardened runtime, signs Sparkle helpers and app bundles inside out, signs and notarizes the DMG, staples and validates the ticket, and assesses Gatekeeper before publishing a regular release. Confirm installation and updates on a clean Mac before wider distribution.
