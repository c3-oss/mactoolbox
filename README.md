[![macOS][mac-shield]][mac-url]
[![Swift][swift-shield]][swift-url]
[![Finder][finder-shield]][finder-url]

# `mactoolbox`

> a native image toolbox for Finder

> **toolbox** /ˈtuːl.bɑːks/ &nbsp;*noun*
> A place to keep the tools you reach for most often.
> MacToolbox puts them one right-click away from your images.

<img src="docs/screenshots/transform.png" alt="The transform Quick Action with conversion, compression, and resize presets" width="456">

`mactoolbox` adds **transform** to Finder’s Quick Actions. It starts with a question
that comes up every time you need to share a photo:

> **Can I turn these HEIC photos into smaller JPEGs and keep the originals?**

Select the photos, open **transform**, and choose **Customize**. Set the format
to JPG, the scale to 20%, and the quality to 80. Finder saves a new copy beside
each original. Everything runs locally.

[mac-shield]: https://img.shields.io/badge/macOS-14%2B-black?logo=apple&style=flat-square
[mac-url]: #install
[swift-shield]: https://img.shields.io/badge/Swift-native-F05138?logo=swift&logoColor=white&style=flat-square
[swift-url]: #build-from-source
[finder-shield]: https://img.shields.io/badge/Finder-Quick%20Actions-007AFF?style=flat-square
[finder-url]: #actions


## What MacToolbox does

- **Convert** still images between PNG, JPG, HEIC, TIFF, and AVIF where the system supports encoding.
- **Compress** an image at its original dimensions. Only smaller results are saved.
- **Resize** each image proportionally, even when the selection mixes portrait and landscape photos.

Copies retain visual orientation and compatible color profiles. Personal metadata,
including GPS and camera details, is stripped. JPG uses white behind transparent pixels.
See [INTENT.md](INTENT.md) for the project’s scope.


## Install

Build on a Mac with Xcode installed. The app targets macOS 14 Sonoma or later.

```sh
git clone https://github.com/c3-oss/mactoolbox.git
cd mactoolbox
./build.sh -configuration Release build
open build/Build/Products/Release/MacToolbox.app
```

To keep the app available after cleaning the build directory, move it to Applications
and open it there. In Finder, right-click an image and open **Quick Actions**.
If **transform** is hidden, choose **Customize** (sometimes under **More**) and
enable it under Finder extensions. You can close the MacToolbox window afterward.


## First transformation

```text
Finder → Quick Actions → transform → Resize → 20%

photo.heic       4000 × 3000
photo-20%.heic    800 × 600
```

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
Finder numbers duplicate names automatically.


## Build from source

```sh
./build.sh test
./build.sh -configuration Release build
open MacToolbox.xcodeproj
```

The shared scheme builds a SwiftUI host app and an AppKit Action Extension.
TransformCore uses Image I/O and Core Image. No third-party packages are required.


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

The current build is signed locally for development. Distribution through the
Mac App Store requires a separate distribution build and review.


## License

This repository is private. No public license has been selected.
