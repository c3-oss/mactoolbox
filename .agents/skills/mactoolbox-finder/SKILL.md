---
name: mactoolbox-finder
description: Edit or verify the MacToolbox Transform Quick Action, SwiftUI panel, activation rule, and Finder file handoff.
---

Check `TransformAction/Info.plist` and `TransformAction/Action.swift` together. Use the action label MacToolbox Transform. The activation predicate checks every attachment. Stage provider files inside their callbacks because URLs can expire. Keep the interface responsive during batches and retain original providers in the completion payload. Finder can remove omitted inputs.

Run the Finder scenarios in `docs/testing.md` with disposable files. Check the actual loaded build using `pluginkit -m -v -i dev.mactoolbox.images.TransformAction`. Report whether a Finder round trip was verified separately from unit tests.
