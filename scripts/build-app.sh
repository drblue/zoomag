#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
identity=${SIGN_IDENTITY:-$(git config --local --get zoomag.signingIdentity 2>/dev/null || true)}
if [ -z "$identity" ]; then
	printf '%s\n' 'Choose a code signing identity before building Zoomag.' \
		'List identities with: security find-identity -v -p codesigning' \
		'Save the chosen fingerprint with: git config --local zoomag.signingIdentity <fingerprint>' >&2
	exit 1
fi

swift build -c release --arch arm64 --product Zoomag
products=$(swift build -c release --arch arm64 --show-bin-path)
mkdir -p build
staging=$(mktemp -d build/.zoomag-release.XXXXXX)
trap 'rm -rf "$staging"' EXIT
app="$staging/Zoomag.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$products/Zoomag" "$app/Contents/MacOS/Zoomag"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
install -m 644 Resources/Zoomag.icns "$app/Contents/Resources/Zoomag.icns"
if [ "$identity" = "-" ]; then
	codesign --force --options runtime --sign - "$app"
else
	codesign --force --options runtime --timestamp --sign "$identity" "$app"
fi
codesign --verify --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="Zoomag-$version-arm64.zip"
ditto -c -k --keepParent "$app" "$staging/$archive"
swift scripts/publish-app.swift "$app" build/Zoomag.app
codesign --verify --strict build/Zoomag.app
mv "$staging/$archive" "build/$archive"
printf 'Built %s/build/Zoomag.app\nPackaged %s/build/%s\n' "$PWD" "$PWD" "$archive"
