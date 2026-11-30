import AppKit
import Carbon
import LoupeCore
import XCTest
@testable import Zoomag

final class ShortcutTests: XCTestCase {
	@MainActor
	func testSavedShortcutPopulatesNativeMenuEquivalentOnRelaunch() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		XCTAssertEqual(preferences.shortcut, .standard)
		let chosen = LoupeShortcut(key: "k", modifiers: [.control, .shift, .command])
		preferences.shortcut = chosen
		let restored = LoupePreferences(store: store).shortcut
		let item = NSMenuItem()
		restored.apply(to: item)
		XCTAssertEqual(restored.label, "⌃⇧⌘K")
		XCTAssertEqual(item.keyEquivalent, "k")
		XCTAssertEqual(item.keyEquivalentModifierMask, [.control, .shift, .command])
		XCTAssertFalse(LoupeShortcut(key: "k", modifiers: .shift).isValid)
		XCTAssertTrue(LoupeShortcut(key: "\u{f705}", modifiers: []).isValid)
	}

	@MainActor
	func testMenuTracksOnlySuccessfullyActivatedShortcut() throws {
		_ = NSApplication.shared
		let app = AppDelegate()
		let competitor = GlobalShortcut()
		let store = UserDefaults.standard
		let previous = store.object(forKey: "shortcut")
		defer {
			app.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
			competitor.unregister()
			if let previous { store.set(previous, forKey: "shortcut") }
			else { store.removeObject(forKey: "shortcut") }
		}
		let menu = NSMenu()
		app.menuNeedsUpdate(menu)
		XCTAssertEqual(menu.items.first?.keyEquivalent, "")
		let mods: LoupeShortcut.Modifiers = [.option, .command, .shift, .control]
		let chosen = LoupeShortcut(key: "\u{f714}", modifiers: mods)
		let occupied = LoupeShortcut(key: "\u{f713}", modifiers: mods)
		XCTAssertNil(app.saveShortcut(chosen))
		XCTAssertEqual(competitor.register(occupied, code: UInt32(kVK_F16)), noErr)
		XCTAssertNotNil(app.saveShortcut(occupied))
		app.menuNeedsUpdate(menu)
		let toggle = try XCTUnwrap(menu.items.first)
		XCTAssertEqual(toggle.title, "Show Loupe")
		XCTAssertEqual(toggle.keyEquivalent, chosen.key)
		XCTAssertEqual(toggle.keyEquivalentModifierMask, [.option, .command, .shift, .control])
		XCTAssertEqual(LoupePreferences().shortcut, chosen)
	}

	@MainActor
	func testConflictKeepsPreviousGlobalRegistrationAndReplacementReleasesIt() {
		_ = NSApplication.shared
		let manager = GlobalShortcut()
		let competing = GlobalShortcut()
		defer { manager.unregister(); competing.unregister() }
		let modifiers: LoupeShortcut.Modifiers = [.option, .command, .shift, .control]
		let old = LoupeShortcut(key: "\u{f715}", modifiers: modifiers)
		let new = LoupeShortcut(key: "\u{f716}", modifiers: modifiers)
		let oldCode = UInt32(kVK_F18)
		let newCode = UInt32(kVK_F19)
		XCTAssertEqual(manager.register(old, code: oldCode), noErr)
		XCTAssertEqual(competing.register(new, code: newCode), noErr)
		XCTAssertNotEqual(manager.register(new, code: newCode), noErr)
		XCTAssertEqual(manager.active, old)
		competing.unregister()
		XCTAssertNotEqual(competing.register(old, code: oldCode), noErr)
		XCTAssertEqual(manager.register(new, code: newCode), noErr)
		XCTAssertEqual(manager.active, new)
		XCTAssertEqual(competing.register(old, code: oldCode), noErr)
	}
}
