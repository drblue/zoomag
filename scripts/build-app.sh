#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
swift build -c release --arch arm64 --product Zoomag
products=$(swift build -c release --arch arm64 --show-bin-path)
app=build/Zoomag.app
mkdir -p "$app/Contents/MacOS"
install -m 755 "$products/Zoomag" "$app/Contents/MacOS/Zoomag"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
printf 'Built %s/%s\n' "$PWD" "$app"
