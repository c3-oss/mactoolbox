MacToolbox supports macOS 14 and later on Apple silicon and Intel.

Download the disk image and checksums.txt into the same folder. Run `shasum -a 256 -c checksums.txt` there to verify the download. Open the DMG, drag MacToolbox into Applications, eject the image, and open the app. Keep one installed copy. In Finder, select an image and choose **Quick Actions → MacToolbox Transform**. Use **Customize** to enable the extension if needed.

The menu bar toolbox includes Transform and optional Launch at Login. Approve the image folder on first export. To receive subsequent updates, choose Update Access in the menu bar and supply a repository-scoped read-only GitHub token. The app checks daily and asks before installing.
