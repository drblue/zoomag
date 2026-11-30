# Zoomag

Zoomag is a menu bar magnifier for teaching on macOS. Point at a detail and
press **Option+Z** (the default shortcut). The live loupe follows the pointer while you click, type
or scroll in the underlying app. Press the same shortcut again to hide it.

## Build and install

On an Apple Silicon Mac with Xcode and its Swift toolchain selected, run:

```sh
swift test
./scripts/build-app.sh
```

Copy `build/Zoomag.app` to Applications and open that copy. The bundle runs
independently of the checkout and can be copied to another compatible Apple
Silicon Mac. The build targets macOS 14 or later. The teaching setup targets
macOS 27.2.1.

The script compiles in release mode, bundles the Finder icon, signs and
verifies the app, and writes `build/Zoomag-<version>-arm64.zip` for transfer.
The default ad hoc signature is suitable for a local build. macOS may
request screen capture permission again after an update.

### Distribution outside the Mac App Store

With a Developer ID Application certificate and its private key in your
keychain, build with `SIGN_IDENTITY="Developer ID Application: …" ./scripts/build-app.sh`.
The script enables the hardened runtime and requests a secure timestamp.
For public distribution, submit the resulting archive using an existing
notarytool keychain profile. Once Apple returns `Accepted`, staple the ticket
to the app and recreate the zip from that stapled copy.

```sh
version=$(plutil -extract CFBundleShortVersionString raw build/Zoomag.app/Contents/Info.plist)
archive="build/Zoomag-$version-arm64.zip"
xcrun notarytool submit "$archive" --keychain-profile "$NOTARY_PROFILE" --wait
# Continue after the submission is accepted.
xcrun stapler staple build/Zoomag.app
xcrun stapler validate build/Zoomag.app
ditto -c -k --keepParent build/Zoomag.app "$archive"
```

See [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## First lesson

1. Quit Zoom It if it already owns Option+Z. If Zoomag reports a conflict,
   open **Settings → Show or hide loupe** to pick another combination, or
   release the shortcut in the other app and choose **Retry Shortcut**. Click
   the shortcut button to select modifiers and a key, then choose **Save**.
   The Show/Hide Loupe menu item displays the active shortcut. The choice
   survives relaunch, and **Default** restores Option+Z when saved.
2. Press **Option+Z** and grant Zoomag screen recording permission when macOS
   asks. If **Quit & Reopen** closes Zoomag and Finder says it is no longer
   open, dismiss the message and launch Zoomag from Applications. Press
   your shortcut again.
3. Use the magnifier in the menu bar or **Settings** to change magnification
   and size. The defaults are 250% and 720 screen points. Enable **Start at Login**
   in Settings to use the shortcut after signing in.
4. For remote teaching, share the entire teaching display and enable pointer
   sharing in the meeting app if available. Check the loupe from the receiving
   device. For a projector, show or mirror the teaching display.

The stream runs while the loupe is active. Frames are processed in memory.
The loupe window is excluded from Zoomag's own capture so the view magnifies
the underlying app.

See the [product requirements and teaching acceptance tests](https://github.com/drblue/zoomag/issues/1).
