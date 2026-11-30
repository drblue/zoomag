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
		preferences.adjust(.zoomIn)
		XCTAssertEqual(preferences.zoom, 3)
		XCTAssertEqual(preferences.size, 720)
		preferences.adjust(.shrink)
		XCTAssertEqual(preferences.size, 600)
		for _ in 0..<20 {
			preferences.adjust(.zoomOut)
			preferences.adjust(.grow)
		}
		XCTAssertEqual(preferences.zoom, 1)
		XCTAssertEqual(preferences.size, 1200)
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.size, 1200)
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
		XCTAssertEqual(restored.shortcut, .standard)
		XCTAssertEqual(restored.shortcut(for: .shrink), LoupeCommand.shrink.defaultShortcut)
	}

	func testNativeHotKeyEventsReachOnlyTheirOwnHandler() throws {
		_ = NSApplication.shared
		let keyboard = ShortcutKeyboard()
		let commands: [LoupeCommand] = [.grow, .shrink, .zoomIn, .zoomOut]
		let bindings = commands.map { _ in GlobalShortcut() }
		defer { bindings.forEach { $0.unregister() } }
		var received: [LoupeCommand] = []
		for (command, binding) in zip(commands, bindings) {
			let value = command.defaultShortcut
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
		XCTAssertEqual(received, commands)
	}

	func testVisibilityAcquiresAndReleasesAllFourBindings() throws {
		_ = NSApplication.shared
		let app = AppDelegate()
		let probe = GlobalShortcut()
		defer {
			app.setLoupeVisible(false)
			probe.unregister()
		}
		for visible in [false, true, false, true, false] {
			app.setLoupeVisible(visible)
			for command in [LoupeCommand.zoomIn, .zoomOut, .grow, .shrink] {
				let value = LoupePreferences().shortcut(for: command)
				let code = try XCTUnwrap(app.keyboard.codes[value.key])
				XCTAssertEqual(probe.register(value, code: code) == noErr, !visible, command.title)
				probe.unregister()
			}
		}
	}
}
