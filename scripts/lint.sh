#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun swift-format lint --strict --recursive MacToolbox TransformAction TransformCore TransformTests scripts
plutil -lint MacToolbox/Info.plist TransformAction/Info.plist MacToolbox.xcodeproj/project.pbxproj
shellcheck build.sh scripts/*.sh
scripts/check-release-notes.sh
actionlint
