#!/bin/bash
# Only touch the two build products from this checkout and our installed app.
set -eu
cd "$(dirname "$0")/.."
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
plugin=Contents/PlugIns/TransformAction.appex
for config in Debug Release; do
    app="$PWD/build/Build/Products/$config/MacToolbox.app"
    if [[ -d "$app" ]]; then
        pluginkit -r "$app/$plugin" >/dev/null 2>&1 || true
        "$lsregister" -u "$app" >/dev/null 2>&1 || true
    fi
done
app="$HOME/Applications/MacToolbox.app"
if [[ -d "$app/$plugin" ]]; then
    "$lsregister" -f "$app"
    pluginkit -a "$app/$plugin"
fi
