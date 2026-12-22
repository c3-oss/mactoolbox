---
name: mactoolbox-images
description: Change or verify image formats, orientation, color, metadata, scaling, compression, or output naming in TransformCore.
---

Start in `TransformCore/Transform.swift`. For format changes, align Format.available, Photo initialization, the extension activation predicate, and the README. Verify encoding on the target macOS version.

Apply EXIF orientation once before computing displayed dimensions. Preserve compatible color profiles and transparency. Encode fresh pixels to keep GPS and authorship out of exports. Quality-only operations must reduce bytes and preserve dimensions. Keep collision-safe writes.

Add a generated sample in TransformTests. Decode the output and inspect actual dimensions, color, alpha, and metadata as relevant. Check the source bytes after each export. Run `./build.sh test`.
