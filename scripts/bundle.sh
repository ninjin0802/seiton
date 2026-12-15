#!/bin/bash
# Builds build/Seiton.app (release, ad-hoc signed).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
bin="$(swift build -c release --show-bin-path)"
app=build/Seiton.app

rm -rf "$app" build/AppIcon.iconset
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Seiton" "$app/Contents/MacOS/"
# Resource bundle goes in Contents/Resources, never the .app root (that breaks signing).
cp -R "$bin/Seiton_Seiton.bundle" "$app/Contents/Resources/"
cp Resources/Info.plist "$app/Contents/"

swift scripts/make-icon.swift Sources/Seiton/Resources/Icons/broom.svg build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$app"
echo "built $app"
