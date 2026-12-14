[![CI][ci-shield]][ci-url]
[![Release][rel-shield]][rel-url]
[![GitHub tag][tag-shield]][tag-url]
[![macOS][mac-shield]][mac-url]
[![Swift][swift-shield]][swift-url]
[![Finder][finder-shield]][finder-url]

# `MacToolbox`

> a native menu bar toolbox for macOS

> **toolbox** /ˈtuːl.bɑːks/ &nbsp;*noun*
> A place to keep the tools you reach for most often.
> Open the toolbox from your menu bar or reach Transform in Finder.

<img src="docs/screenshots/transform.png" alt="The MacToolbox Transform Quick Action with conversion, compression, and resize presets" width="456">

`MacToolbox` adds **MacToolbox Transform** to Finder’s Quick Actions. It starts with a question
that comes up every time you need to share a photo:

> **Can I turn these HEIC photos into smaller JPEGs and keep the originals?**

Select the photos, open **MacToolbox Transform**, and choose **Customize**. Set the format
to JPG, the scale to 20%, and the quality to 80. MacToolbox saves a new copy beside
each original. Everything runs locally.

[ci-shield]: https://img.shields.io/github/actions/workflow/status/c3-oss/mactoolbox/ci.yml?label=ci&logo=github&style=flat-square
[ci-url]: https://github.com/c3-oss/mactoolbox/actions/workflows/ci.yml
[rel-shield]: https://img.shields.io/github/actions/workflow/status/c3-oss/mactoolbox/release.yml?label=release&logo=github&style=flat-square
[rel-url]: https://github.com/c3-oss/mactoolbox/actions/workflows/release.yml
[tag-shield]: https://img.shields.io/github/tag/c3-oss/mactoolbox.svg?logo=git&logoColor=FFF&style=flat-square
[tag-url]: https://github.com/c3-oss/mactoolbox/releases
[mac-shield]: https://img.shields.io/badge/macOS-14%2B-black?logo=apple&style=flat-square
[mac-url]: #install
[swift-shield]: https://img.shields.io/badge/Swift-native-F05138?logo=swift&logoColor=white&style=flat-square
[swift-url]: #build-from-source
[finder-shield]: https://img.shields.io/badge/Finder-Quick%20Actions-d74b12?style=flat-square
[finder-url]: #actions


## What MacToolbox does

- **Convert** still images between PNG, JPG, HEIC, TIFF, and AVIF where the system supports encoding.
- **Compress** an image at its original dimensions. Only smaller results are saved.
- **Resize** each image proportionally, even when the selection mixes portrait and landscape photos.

Copies retain visual orientation and compatible color profiles. Personal metadata,
including GPS and camera details, is stripped. JPG uses white behind transparent pixels.
See [INTENT.md](INTENT.md) for the project’s scope.


## Install

Download the universal DMG from [Releases](https://github.com/c3-oss/mactoolbox/releases).
Drag MacToolbox to Applications, eject the disk image, and open the app.
Keep one copy installed. The app supports macOS 14 or later on Apple silicon and Intel.

Regular releases use Developer ID signing and Apple notarization. Development prereleases use ad hoc signing and may be blocked by Gatekeeper. See the [installation notes](docs/release-notes.md).

In Finder, right-click an image and open **Quick Actions**.
If **MacToolbox Transform** is hidden, choose **Customize** (sometimes under **More**) and
enable it under Finder extensions. You can close the MacToolbox window afterward.

<img src="docs/screenshots/quick-action.png" alt="MacToolbox Transform in Quick Actions" width="192">

## Menu bar

<img src="docs/screenshots/menu-bar.png" alt="Monochrome Guava menu bar icon" width="36">

The first launch opens the tool catalog. Close the window to keep MacToolbox in the menu bar without a Dock icon. Use **Open MacToolbox…** to return. **Launch at Login** is off by default.

<img src="docs/screenshots/catalog.png" alt="MacToolbox tool catalog" width="540">

MacToolbox checks daily while running. Use **Check Automatically** to change this or **Check for Updates…** to check immediately. Approve an update to install it after closing any Transform panels. Version 0.3.0 and later use public downloads. If an older build prompts for a GitHub token, install the latest DMG once and revoke any token dedicated to MacToolbox.

## First transformation

```text
Finder → Quick Actions → MacToolbox Transform → Resize → 20%

photo.heic       4000 × 3000
photo-20%.heic    800 × 600
```

On the first export to a folder, allow access if prompted. MacToolbox remembers the folder on this Mac.
Scale applies to both dimensions. Quality controls encoding and does not specify
a percentage reduction in file size.


## Actions

| Action | What it does |
| --- | --- |
| Convert to | Save a copy in the selected format |
| Light / Medium / Strong | Encode at quality 90, 75, or 50 |
| Optimize Losslessly | Compress PNG or TIFF without changing pixel values |
| 20% / 25% / 50% / 75% | Scale each image relative to its own dimensions |
| Customize | Combine format, scale, and quality in one pass |
| Cancel | Discard the pending batch |

If a file fails, review the errors and choose whether to save the successful copies.
MacToolbox numbers duplicate names automatically.


## Build from source

```sh
git clone https://github.com/c3-oss/mactoolbox.git
cd mactoolbox
./build.sh test
scripts/install.sh
```

Install Xcode in Applications. The install script builds Release and updates
`/Applications/MacToolbox.app`. Close any open transform panels first.
Run `scripts/registrations.sh` after building directly in Xcode with this checkout’s
build folder to unregister temporary Debug and Release copies. The build wrapper
handles this automatically.

The shared scheme builds a SwiftUI host app and an AppKit Action Extension.
TransformCore uses Image I/O and Core Image. Xcode resolves Sparkle for app updates.


## Documentation map

| Document | Contents |
| --- | --- |
| [Intent](INTENT.md) | Product goals and scope |
| [Testing](docs/testing.md) | Automated tests and Finder checks |
| [Agent guide](AGENTS.md) | Project structure and development workflow |


## For AI agents

Start with [INTENT.md](INTENT.md) and [AGENTS.md](AGENTS.md).
Claude Code and Codex share [three project skills](.agents/skills) covering
development, image processing, and Finder integration.


## Releases

Push a tag such as `v0.3.0` after CI passes on `master`. The release workflow runs CI again,
builds a universal DMG, checks the mounted app and extension, and publishes the DMG,
SHA-256 checksums, and signed Sparkle feed on GitHub. For a local package, run `scripts/package.sh`
after building Release. Outputs go to `build/dist/`. See [distribution](docs/distribution.md) for update signing and notarization.

[Compare the ten icon concepts](docs/screenshots/concepts.png). The app uses Guava (08) with monochrome versions for the menu bar and Finder.


## License

To the extent possible under law, [Caian Ertl][me] has waived __all copyright
and related or neighboring rights to this work__. In the spirit of _freedom of
information_, I encourage you to fork, modify, change, share, or do whatever
you like with this project! [`^C ^V`][kopimi]

[![License][cc-shield]][cc-url]

[me]: https://github.com/upsetbit
[cc-shield]: .github/assets/cc-0.svg
[cc-url]: https://creativecommons.org/publicdomain/zero/1.0/
[kopimi]: https://kopimi.com

The [CC0 dedication](LICENSE) covers MacToolbox’s original code, documentation, and artwork.
[Sparkle and its bundled dependencies](Sparkle-LICENSE.txt) retain their respective licenses.
