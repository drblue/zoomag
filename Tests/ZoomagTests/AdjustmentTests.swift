import AppKit
import Carbon
import LoupeCore
import XCTest
@testable import Zoomag

@MainActor
final class AdjustmentTests: XCTestCase {
	func testEachAdjustmentUsesTheNextPresetAndStopsAtTheEnds() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		let display = CGSize(width: 1920, height: 1080)
		preferences.adjust(.zoomIn, on: display)
		XCTAssertEqual(preferences.zoom, 3)
		XCTAssertEqual(preferences.dimensions.longSide, 720)
		preferences.adjust(.shrink, on: display)
		XCTAssertEqual(preferences.dimensions.longSide, 600)
		for _ in 0..<20 {
			preferences.adjust(.zoomOut, on: display)
			preferences.adjust(.grow, on: display)
		}
		XCTAssertEqual(preferences.zoom, 1)
		XCTAssertEqual(preferences.dimensions.longSide, 1200)
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.dimensions.longSide, 1200)
		XCTAssertEqual(restored.zoom, 1)
	}

	func testCustomizedAdjustmentSurvivesRelaunchWithoutChangingToggle() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		let chosen = LoupeShortcut(key: "p", modifiers: [.control, .shift])
		preferences.setShortcut(chosen, for: .grow)
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.shortcut(for: .grow), chosen)
		XCTAssertEqual(restored.shortcut(for: .toggle), .standard)
		XCTAssertEqual(restored.shortcut(for: .shrink), LoupeCommand.shrink.defaultShortcut)
	}

	func testMenuSelectsFixedRatioAndRestoresMatchDisplay() throws {
		_ = NSApplication.shared
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		let app = AppDelegate(preferences: preferences)
		let menu = NSMenu()
		for desired in [LoupeAspect.thirtyTwoNine, .screen] {
			app.menuNeedsUpdate(menu)
			let ratios = try XCTUnwrap(menu.item(withTitle: "Aspect Ratio")?.submenu)
			let checked = try XCTUnwrap(ratios.item(withTitle: preferences.dimensions.aspect.title))
			XCTAssertEqual(checked.state, .on)
			let index = ratios.indexOfItem(withTitle: desired.title)
			XCTAssertGreaterThanOrEqual(index, 0)
			guard index >= 0 else { return }
			ratios.performActionForItem(at: index)
			XCTAssertEqual(preferences.dimensions.aspect, desired)
		}
	}

	// Leave the user's live teaching shortcuts available while running these tests.
	private var testBindings: [(LoupeCommand, LoupeShortcut)] {
		zip(LoupeCommand.allCases.filter { $0 != .toggle }, 0xf70c...0xf713).map { command, scalar in
			(command, LoupeShortcut(key: String(UnicodeScalar(scalar)!), modifiers: [.control, .option, .shift, .command]))
		}
	}

	func testNativeHotKeyEventsReachOnlyTheirOwnHandler() throws {
		_ = NSApplication.shared
		let keyboard = ShortcutKeyboard()
		let shortcuts = testBindings
		let bindings = shortcuts.map { _ in GlobalShortcut() }
		defer { bindings.forEach { $0.unregister() } }
		var received: [LoupeCommand] = []
		for ((command, value), binding) in zip(shortcuts, bindings) {
			let code = try XCTUnwrap(keyboard.codes[value.key])
			XCTAssertEqual(binding.register(value, code: code), noErr)
			binding.onPress = { received.append(command) }
		}
		for binding in bindings {
			for kind in [kEventHotKeyPressed, kEventHotKeyReleased] {
				var event: EventRef?
				XCTAssertEqual(CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kind), 0, 0, &event), noErr)
				let keyEvent = try XCTUnwrap(event)
				var id = EventHotKeyID(signature: 0x5A4D4147, id: binding.registrationID)
				XCTAssertEqual(SetEventParameter(keyEvent, EventParamName(kEventParamDirectObject),
					EventParamType(typeEventHotKeyID), MemoryLayout.size(ofValue: id), &id), noErr)
				XCTAssertEqual(SendEventToEventTarget(keyEvent, GetApplicationEventTarget()), noErr)
				ReleaseEvent(keyEvent)
			}
		}
		XCTAssertEqual(received, shortcuts.map { $0.0 })
	}

	func testVisibilityAcquiresAndReleasesAllAdjustmentBindings() throws {
		_ = NSApplication.shared
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let preferences = LoupePreferences(store: store)
		let shortcuts = testBindings
		for (command, value) in shortcuts { preferences.setShortcut(value, for: command) }
		let keyboard = ShortcutKeyboard()
		let app = AppDelegate(preferences: preferences)
		let probe = GlobalShortcut()
		defer {
			app.setLoupeVisible(false)
			probe.unregister()
		}
		for visible in [false, true, false, true, false] {
			app.setLoupeVisible(visible)
			for (command, value) in shortcuts {
				let code = try XCTUnwrap(keyboard.codes[value.key])
				XCTAssertEqual(probe.register(value, code: code) == noErr, !visible, command.title)
				probe.unregister()
			}
		}
	}
}
