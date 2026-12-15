#!/bin/bash
# Builds build/Seiton-<version>.dmg (the app plus an Applications shortcut to drag it onto).
set -euo pipefail
cd "$(dirname "$0")/.."

bash scripts/bundle.sh
version=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
stage=build/dmg
rm -rf "$stage" "build/Seiton-$version.dmg"
mkdir -p "$stage"
cp -R build/Seiton.app "$stage/"
ln -s /Applications "$stage/Applications"
hdiutil create -volname "Seiton $version" -srcfolder "$stage" -format UDZO -ov "build/Seiton-$version.dmg" >/dev/null
rm -rf "$stage"
echo "built build/Seiton-$version.dmg"
