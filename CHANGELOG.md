# Changelog

Versions and build numbers match the app's Info.plist.

## 1.4.0 (build 8)

### Added

- The loupe follows the aspect ratio of the display under the pointer by default. Choose Match Display, 1:1, 4:3, 16:9, 21:9 or 32:9 in the menu bar or Settings. Existing size preferences set the longest side.
- While the loupe is visible, Control–Option–Shift and an arrow adjust its width or height independently. Zoomag remembers the custom proportions. Each shortcut can be changed in Settings.

## 1.3.2 (build 7)

Apple Silicon release built from `8385ea4` and signed with Apple Development on 2026-12-02.

### Fixed

- Settings checks for shortcut conflicts even when the loupe is hidden. A failed change keeps the previous shortcut, and Retry checks the selected command. Existing toggle bindings take priority over new adjustment defaults.
- Capture errors during a lesson appear in the menu bar, so typing can continue in the active app. Rapid toggles and display changes let each stream finish starting before stopping it.
- VoiceOver reads the current shortcut in Settings. Rebuilding the app replaces the entire bundle so removed resources cannot invalidate the signature.

## 1.3.1 (build 6)

### Changed

- The loupe border scales from 3 to 5 points with the display’s logical resolution and renders at the display’s pixel density on Retina screens. A thin dark outer line keeps the light border visible against bright backgrounds.

## 1.3.0 (build 5)

### Added

- While the loupe is visible, hold Control–Shift–Command and press ↑ or ↓ to adjust magnification, or → or ← to adjust its size. Each press moves one preset. Hiding the loupe releases all four shortcuts for other apps.
- Each adjustment shortcut can be recorded in Settings and appears next to its command in the menu bar.

## 1.2.0 (build 4)

### Changed

- Click the shortcut in Settings and press the desired combination to record it. Escape cancels the change. Control-click the shortcut to restore Option+Z.
- Release builds reuse a configured signing identity so macOS can recognize Zoomag across updates.

## 1.1.0 (build 3)

### Added

- The global show/hide shortcut can be changed in Settings. Zoomag remembers it across launches and displays the active combination beside the menu command. If a new combination is already taken, the previous shortcut stays active.

## 1.0.1 (build 2)

### Added

- Zoomag has its own Finder icon. The build script also packages the standalone Apple Silicon app as a versioned ZIP for transfer to another Mac.

## 1.0 (build 1)

### Added

- A live menu bar loupe follows the pointer across displays. Option+Z shows or hides it while clicks, scrolling and typing continue in the underlying app.
- Magnification and size can be changed independently in Settings or from the menu bar. The defaults are 250% and 720 points, and both settings persist across launches.
- Start at Login is optional. Zoomag provides setup guidance for screen capture permission and reports shortcut conflicts.

### Fixed

- The border leaves targets visible at display edges and corners. Option+Z follows the Z key on keyboard layouts such as QWERTZ and AZERTY.
