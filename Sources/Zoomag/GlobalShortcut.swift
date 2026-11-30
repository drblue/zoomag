import Carbon
import LoupeCore

@MainActor
final class GlobalShortcut {
	private var registration: EventHotKeyRef?
	private var handler: EventHandlerRef?
	private static let signature: OSType = 0x5A4D4147 // ZMAG
	private static var nextID: UInt32 = 0
	private(set) var registrationID: UInt32 = 0
	private var registeredCode: UInt32?
	private var keyIsDown = false
	private(set) var active: LoupeShortcut?
	var onPress: (() -> Void)?

	func register(_ shortcut: LoupeShortcut, code: UInt32) -> OSStatus {
		if active == shortcut && code == registeredCode { return noErr }
		if handler == nil {
			let events = [UInt32(kEventHotKeyPressed), UInt32(kEventHotKeyReleased)].map {
				EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: $0)
			}
			let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
				guard let event, let context else { return OSStatus(eventNotHandledErr) }
				var id = EventHotKeyID()
				let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
					EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
				guard status == noErr, id.signature == GlobalShortcut.signature else {
					return OSStatus(eventNotHandledErr)
				}
				let manager = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
				return MainActor.assumeIsolated {
					guard manager.active != nil, id.id == manager.registrationID else {
						return OSStatus(eventNotHandledErr)
					}
					let wasDown = manager.keyIsDown
					manager.keyIsDown = GetEventKind(event) == UInt32(kEventHotKeyPressed)
					if !wasDown && manager.keyIsDown { manager.onPress?() }
					return noErr
				}
			}, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
			if status != noErr { return status }
		}
		var mask = 0
		if shortcut.modifiers.contains(.option) { mask |= optionKey }
		if shortcut.modifiers.contains(.command) { mask |= cmdKey }
		if shortcut.modifiers.contains(.control) { mask |= controlKey }
		if shortcut.modifiers.contains(.shift) { mask |= shiftKey }

		// Acquire the replacement first. On conflict the current binding and
		// its press/release state remain intact.
		Self.nextID &+= 1
		let next = Self.nextID
		var candidate: EventHotKeyRef?
		let status = RegisterEventHotKey(code, UInt32(mask), EventHotKeyID(signature: Self.signature, id: next),
			GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &candidate)
		guard status == noErr else { return status }
		if let registration { UnregisterEventHotKey(registration) }
		registration = candidate
		active = shortcut
		registeredCode = code
		registrationID = next
		keyIsDown = false
		return noErr
	}

	func unregister() {
		if let registration { UnregisterEventHotKey(registration) }
		if let handler { RemoveEventHandler(handler) }
		registration = nil
		handler = nil
		registeredCode = nil
		active = nil
		keyIsDown = false
	}
}
