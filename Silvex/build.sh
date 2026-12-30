#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build the launcher. No games or user settings are copied.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd -P)
root=$(cd "$here/.." && pwd -P)
cd "$here"
out="$here/build"
mkdir -p "$out/.staging.noindex"
build=$(mktemp -d "$out/.staging.noindex/release.XXXXXXXX")
app="$build/Silvex.app"
res="$app/Contents/Resources"
bin="$app/Contents/MacOS/Silvex"
mkdir -p "$res" "$(dirname "$bin")"
cp Info.plist "$app/Contents/"
mkdir "$res/Assets"
cp Assets/* "$res/Assets/"
cp "$root/Scripts/Play Silvex.command" "$root/Scripts/"{stack,install,engine}.zsh "$root/NOTICE" "$root/LICENSE" "$res/"
cp -R "$root/Scripts/Patches" "$res/"
# ENGINE_DIR: what Engine/pack.py made. Without it, Silvex builds the engine on the user's Mac.
if [[ -n ${ENGINE_DIR:-} ]]; then
    [[ $(shasum -a 256 < "$ENGINE_DIR/Engine.tar.xz") == "$(sed -n 's/^sha256=//p' "$ENGINE_DIR/Engine.txt")  -" ]]
    cp "$ENGINE_DIR/Engine.tar.xz" "$ENGINE_DIR/Engine.txt" "$res/"
fi
swiftc -O -parse-as-library -swift-version 5 -target arm64-apple-macos15.0 \
    -module-cache-path "$out/ModuleCache" \
    Source/*/*.swift -o "$bin"
# Names of the code, for debuggers only.
strip -x "$bin"
"$bin" --artwork "$build/previews"
iconutil -c icns "$build/previews/Silvex.iconset" -o "$res/Silvex.icns"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
printf 'Built %s\n' "$app"
if [[ ${1:-} == --dmg ]]; then
    mkdir "$build/disk"
    ditto --noextattr --norsrc "$app" "$build/disk/Silvex.app"
    ln -s /Applications "$build/disk/Applications"
    mkdir "$build/disk/.background"
    cp Disk/background.tiff "$build/disk/.background/"
    /usr/bin/python3 Disk/layout.py "$build/disk/.DS_Store"
    dmg="$build/Silvex.dmg"
    hdiutil create -volname Silvex -srcfolder "$build/disk" -fs HFS+ -format ULMO "$dmg"
    hdiutil verify "$dmg"
    (cd "$build" && shasum -a 256 "$(basename "$dmg")" > SHA256SUMS.txt)
fi
