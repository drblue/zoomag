# Changelog

Versions and build numbers match the app's Info.plist.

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
