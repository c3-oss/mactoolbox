# Testing

Run `./build.sh test` on macOS with Xcode installed. The tests generate temporary images and clean up after themselves.

## Finder checklist

1. Build Release, open the app, and enable **transform** under Finder extensions. Check the registered path with `pluginkit -m -v -i dev.mactoolbox.images.TransformAction`.
2. In a scratch folder, select a HEIC image. Verify **Quick Actions → transform** appears. Try a PDF, a folder, and a mixed image and PDF selection. The action should stay hidden for each.
3. Convert HEIC to PNG twice. Verify both copies and compare the original checksum. Repeat with JPG. Check that transparent pixels become white in JPG.
4. Select several images. Apply **20%** and verify that a 4000 × 3000 image becomes 800 × 600. Check the other images against their own dimensions.
5. Try **Customize** with JPG, 20%, and quality 80. Expect one copy per input. Verify portrait orientation, color, and missing GPS metadata with Preview’s inspector.
6. Try compression on an already optimized PNG and a large JPEG. Only smaller copies should be saved. Cancel a batch before completion and confirm that no copies appear.
7. Include a damaged image alongside a valid one. Review the error, save the valid copy, and verify both originals remain intact.
