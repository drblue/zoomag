# Zoomag

Zoomag is a menu bar magnifier for teaching on macOS. Point at a detail and
press **Option+Z** (the default shortcut). The live loupe follows the pointer while you click, type
or scroll in the underlying app. Press the same shortcut again to hide it.

See the [changelog](CHANGELOG.md) for changes in each version.

## Adjust the visible loupe

Hold **Control + Shift + Command** and press an arrow:

| Arrow | Action |
| --- | --- |
| ↑ / ↓ | Increase / decrease magnification |
| → / ← | Increase / decrease the size of the loupe |

Hold **Control + Option + Shift** and press **← / →** to change width or
**↓ / ↑** to change height by 40 screen points. This changes only the chosen
dimension and selects **Custom**. Choose **Aspect Ratio → Match Display** to
follow the display under the pointer again. The same menu offers 1:1, 4:3,
16:9, 21:9 and 32:9. Zoomag remembers the selection after relaunch.

Size presets set the longest side and preserve the selected proportions.
Each overall size or magnification adjustment moves one preset. At the smallest and largest preset the value
stays put. Zoomag releases the adjustment shortcuts whenever the loupe disappears.
To customize one, click its shortcut in **Settings → While the loupe is
visible** and press your preferred combination.

## Build and install

On an Apple Silicon Mac with Xcode, choose an Apple Development signing
identity for personal builds. Create it in Xcode under **Settings → Apple
Accounts → Manage Certificates** if needed. List the identities and save the
fingerprint of your chosen certificate in this checkout once:

```sh
security find-identity -v -p codesigning
git config --local zoomag.signingIdentity "PASTE_CERTIFICATE_FINGERPRINT_HERE"
```

Then run:

```sh
swift test
./scripts/build-app.sh
```

Copy `build/Zoomag.app` to Applications and open that copy. The bundle runs
independently of the checkout. For copies downloaded on another Mac,
Gatekeeper may require approval for an Apple Development build. The Developer ID
and notarization steps below cover distribution to others. The build targets macOS 14 or later. The teaching setup targets
macOS 27.2.1.

The script compiles in release mode, bundles the Finder icon, signs and
verifies the app, and writes `build/Zoomag-<version>-arm64.zip` for transfer.
Use the same signing identity and bundle identifier across updates so macOS
can recognize Zoomag. Switching from an ad hoc build may require a new
screen capture grant. The build stops if no identity is configured. For
a disposable local build, explicitly set `SIGN_IDENTITY=-`.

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
   the shortcut button and press the desired combination. Release the key to
   save it, or press Escape to cancel.
   The Show/Hide Loupe menu item displays the active shortcut. The choice
   survives relaunch. To restore Option+Z, Control-click the shortcut button
   and choose **Restore Default**. If macOS or another app intercepts a
   combination before it reaches Zoomag, release it there first.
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
