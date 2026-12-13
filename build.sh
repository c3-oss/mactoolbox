#!/bin/bash
set -eu
unset LD CC CXX AR LIBTOOL CFLAGS LDFLAGS
cd "$(dirname "$0")"
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export SDKROOT
SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
if [[ -z "${CI:-}" ]]; then trap scripts/registrations.sh EXIT; fi
xcodebuild -project MacToolbox.xcodeproj -scheme MacToolbox -derivedDataPath build -destination 'platform=macOS' "$@"
