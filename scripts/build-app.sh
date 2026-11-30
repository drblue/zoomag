#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
swift build -c release --arch arm64 --product Zoomag
products=$(swift build -c release --arch arm64 --show-bin-path)
app=build/Zoomag.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$products/Zoomag" "$app/Contents/MacOS/Zoomag"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
install -m 644 Resources/Zoomag.icns "$app/Contents/Resources/Zoomag.icns"
if [ "${SIGN_IDENTITY:--}" = "-" ]; then
	codesign --force --options runtime --sign - "$app"
else
	codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
fi
codesign --verify --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="build/Zoomag-$version-arm64.zip"
ditto -c -k --keepParent "$app" "$archive"
printf 'Built %s/%s\nPackaged %s/%s\n' "$PWD" "$app" "$PWD" "$archive"
