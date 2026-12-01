import AppKit
import Carbon
import LoupeCore

@MainActor
final class ShortcutRecorder: NSObject, ObservableObject {
	@Published private(set) var prompt: String?
	@Published private(set) var error: String?
	var isRecording: Bool { prompt != nil }

	private var monitor: Any?
	private var pending: (code: UInt16, shortcut: LoupeShortcut)?

	func begin(in window: NSWindow, keyboard: ShortcutKeyboard, save: @escaping (LoupeShortcut) -> String?) {
		cancel()
		prompt = "Press shortcut…"
		for name in [NSWindow.didResignKeyNotification, NSWindow.willCloseNotification] {
			NotificationCenter.default.addObserver(self, selector: #selector(cancel), name: name, object: window)
		}
		monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .leftMouseDown, .rightMouseDown]) {
			[weak self, weak window] event in
			guard let self else { return event }
			guard let window, window.isKeyWindow, (event.window ?? NSApp.keyWindow) === window,
				event.type == .keyDown || event.type == .keyUp else {
				self.cancel()
				return event
			}
			self.handle(event, keyboard: keyboard, save: save)
			return nil
		}
	}

	func handle(_ event: NSEvent, keyboard: ShortcutKeyboard, save: (LoupeShortcut) -> String?) {
		guard isRecording else { return }
		if event.type == .keyUp {
			// Register after release so the recording gesture cannot toggle the loupe.
			guard let pending, pending.code == event.keyCode else { return }
			self.pending = nil
			if let message = save(pending.shortcut) {
				error = message
				prompt = "Try another…"
			} else {
				cancel()
			}
			return
		}
		guard event.type == .keyDown, !event.isARepeat else { return }
		if event.keyCode == kVK_Escape { cancel(); return }
		guard pending == nil else { return }
		guard let value = keyboard.shortcut(for: event), value.isValid else {
			error = "Press a key with Control, Option or Command, or press a function key."
			return
		}
		error = nil
		prompt = value.label
		pending = (event.keyCode, value)
	}

	func reject(_ message: String) {
		error = message
		prompt = "Try another…"
		pending = nil
	}

	@objc func cancel() {
		if let monitor { NSEvent.removeMonitor(monitor) }
		monitor = nil
		NotificationCenter.default.removeObserver(self)
		pending = nil
		prompt = nil
		error = nil
	}
}
