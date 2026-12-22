---
name: mactoolbox-dev
description: Build, test, or troubleshoot the MacToolbox app and Finder extension in Xcode, or prepare and verify MacToolbox releases.
---

## Xcode builds and tests

Run `./build.sh test` and `./build.sh -configuration Release build` from the repository root. The wrapper selects Xcode’s SDK and clears compiler overrides inherited from Nix shells. If the build fails before compiling, check the selected Xcode path in the wrapper.

The shared MacToolbox scheme builds the app, embeds TransformAction, and runs TransformTests against TransformCore. Add new Swift sources to the corresponding target in the project. Check the final bundle with `codesign --verify --deep --strict build/Build/Products/Release/MacToolbox.app`. Local signing is for development. Keep personal signing settings out of the project.

## Public copy and releases

For README, release, and distribution changes, apply the public writing rules in `AGENTS.md`.

When preparing a release, follow `docs/distribution.md`. Review the user-facing changes since the previous release and write only those changes in `docs/releases/vX.Y.Z.md`. Run `scripts/check-release-notes.sh vX.Y.Z` before tagging. Verify the published text matches that file and that the update title contains only the product name and version.
