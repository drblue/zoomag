import AppKit
import Carbon
import LoupeCore
import XCTest
@testable import Zoomag

@MainActor
final class ShortcutRecorderTests: XCTestCase {
	func testRecordsPhysicalKeyWithoutOptionTranslationAndCommitsOnRelease() throws {
		_ = NSApplication.shared
		let window = NSWindow()
		let recorder = ShortcutRecorder()
		let keyboard = ShortcutKeyboard()
		let code = try XCTUnwrap(keyboard.codes["z"])
		var saved: [LoupeShortcut] = []
		let save: (LoupeShortcut) -> String? = { saved.append($0); return nil }
		recorder.begin(in: window, keyboard: keyboard, save: save)
		defer { recorder.cancel() }
		recorder.handle(event(.keyDown, code: code, flags: [.option, .shift]), keyboard: keyboard, save: save)
		XCTAssertTrue(saved.isEmpty)
		XCTAssertEqual(recorder.prompt, "⌥⇧Z")
		recorder.handle(event(.keyUp, code: code), keyboard: keyboard, save: save)
		XCTAssertEqual(saved, [LoupeShortcut(key: "z", modifiers: [.option, .shift])])
		XCTAssertFalse(recorder.isRecording)
	}

	func testEscapeAndFocusLossDiscardIncompleteShortcut() throws {
		_ = NSApplication.shared
		let window = NSWindow()
		let recorder = ShortcutRecorder()
		let keyboard = ShortcutKeyboard()
		let save: (LoupeShortcut) -> String? = { _ in XCTFail("Cancelled shortcut was saved"); return nil }
		defer { recorder.cancel() }
		recorder.begin(in: window, keyboard: keyboard, save: save)
		recorder.handle(event(.keyDown, code: UInt32(kVK_Escape)), keyboard: keyboard, save: save)
		XCTAssertFalse(recorder.isRecording)
		recorder.begin(in: window, keyboard: keyboard, save: save)
		let code = try XCTUnwrap(keyboard.codes["z"])
		recorder.handle(event(.keyDown, code: code, flags: .option), keyboard: keyboard, save: save)
		NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
		recorder.handle(event(.keyUp, code: code), keyboard: keyboard, save: save)
		XCTAssertFalse(recorder.isRecording)
	}

	private func event(_ type: NSEvent.EventType, code: UInt32, flags: NSEvent.ModifierFlags = []) -> NSEvent {
		NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: 0,
			windowNumber: 0, context: nil, characters: "Ω", charactersIgnoringModifiers: "z",
			isARepeat: false, keyCode: UInt16(code))!
	}
}
