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
		XCTAssertEqual(preferences.shortcut(for: .toggle), .standard)
		let chosen = LoupeShortcut(key: "k", modifiers: [.control, .shift, .command])
		preferences.setShortcut(chosen, for: .toggle)
		let restored = LoupePreferences(store: store).shortcut(for: .toggle)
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
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let app = AppDelegate(preferences: LoupePreferences(store: store))
		let competitor = GlobalShortcut()
		defer {
			app.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
			competitor.unregister()
		}
		let menu = NSMenu()
		app.menuNeedsUpdate(menu)
		XCTAssertEqual(menu.items.first?.keyEquivalent, "")
		let mods: LoupeShortcut.Modifiers = [.option, .command, .shift, .control]
		let chosen = LoupeShortcut(key: "\u{f714}", modifiers: mods)
		let occupied = LoupeShortcut(key: "\u{f713}", modifiers: mods)
		XCTAssertNil(app.saveShortcut(chosen, for: .toggle))
		XCTAssertEqual(competitor.register(occupied, code: UInt32(kVK_F16)), noErr)
		XCTAssertNotNil(app.saveShortcut(occupied, for: .toggle))
		app.menuNeedsUpdate(menu)
		let toggle = try XCTUnwrap(menu.items.first)
		XCTAssertEqual(toggle.title, "Show Loupe")
		XCTAssertEqual(toggle.keyEquivalent, chosen.key)
		XCTAssertEqual(toggle.keyEquivalentModifierMask, [.option, .command, .shift, .control])
		XCTAssertEqual(LoupePreferences(store: store).shortcut(for: .toggle), chosen)
	}

	@MainActor
	func testHiddenAdjustmentChecksConflictsAndReleasesItsProbe() throws {
		_ = NSApplication.shared
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		let app = AppDelegate(preferences: preferences)
		let competitor = GlobalShortcut()
		defer { competitor.unregister() }
		let desired = LoupeShortcut(key: "\u{f716}", modifiers: [.control, .option, .shift, .command])
		let code = UInt32(kVK_F19)
		XCTAssertEqual(competitor.register(desired, code: code), noErr)
		XCTAssertNotNil(app.saveShortcut(desired, for: .grow))
		XCTAssertEqual(preferences.shortcut(for: .grow), LoupeCommand.grow.defaultShortcut)
		competitor.unregister()
		XCTAssertNil(app.saveShortcut(desired, for: .grow))
		XCTAssertEqual(competitor.register(desired, code: code), noErr)
		app.setLoupeVisible(true)
		app.setLoupeVisible(false)
		app.retryShortcut(for: .grow)
		XCTAssertNotNil(app.shortcutProblems[.grow])
		competitor.unregister()
		app.retryShortcut(for: .grow)
		XCTAssertNil(app.shortcutProblems[.grow])
		XCTAssertEqual(competitor.register(desired, code: code), noErr)
	}

	@MainActor
	func testExistingToggleTakesPriorityOverDuplicateAdjustment() throws {
		_ = NSApplication.shared
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		// Exercise migration precedence without reserving the installed app's default arrows.
		let oldToggle = LoupeShortcut(key: "\u{f716}", modifiers: [.control, .option, .shift, .command])
		preferences.setShortcut(oldToggle, for: .toggle)
		preferences.setShortcut(oldToggle, for: .grow)
		let app = AppDelegate(preferences: preferences)
		defer { app.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification)) }
		app.retryShortcut(for: .toggle)
		app.setLoupeVisible(true)
		XCTAssertNil(app.shortcutProblems[.toggle])
		XCTAssertTrue(app.shortcutProblems[.grow]?.contains(LoupeCommand.toggle.title) == true)
		let replacement = LoupeShortcut(key: "\u{f715}", modifiers: [.control, .option, .shift, .command])
		XCTAssertNil(app.saveShortcut(replacement, for: .toggle))
		XCTAssertNil(app.shortcutProblems[.grow])
		XCTAssertEqual(preferences.shortcut(for: .grow), oldToggle)
	}

	@MainActor
	func testRuntimeCaptureErrorOffersRecoveryWithoutOpeningSettings() {
		_ = NSApplication.shared
		let app = AppDelegate()
		let window = NSApp.keyWindow
		app.reportCaptureProblem("The display disconnected.")
		let menu = NSMenu()
		app.menuNeedsUpdate(menu)
		XCTAssertEqual(app.captureProblem, "The display disconnected.")
		XCTAssertNotNil(menu.item(withTitle: "Screen Capture Settings…"))
		XCTAssertTrue(window === NSApp.keyWindow)
		XCTAssertFalse(NSApp.windows.contains { $0.title == "Zoomag Settings" && $0.isVisible })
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
