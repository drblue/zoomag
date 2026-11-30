import Carbon

/// Register only Option+Z. Carbon hot keys do not monitor other keystrokes.
@MainActor
final class GlobalShortcut {
	private var registration: EventHotKeyRef?
	private var handler: EventHandlerRef?
	private var keyIsDown = false
	var toggle: (() -> Void)?

	func register() -> OSStatus {
		if registration != nil { return noErr }
		if handler == nil {
			let events = [UInt32(kEventHotKeyPressed), UInt32(kEventHotKeyReleased)].map {
				EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: $0)
			}
			let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
				guard let event, let context else { return OSStatus(eventNotHandledErr) }
				var id = EventHotKeyID()
				let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
					EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
				guard status == noErr, id.signature == 0x5A4D4147, id.id == 1 else {
					return OSStatus(eventNotHandledErr)
				}
				let shortcut = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
				MainActor.assumeIsolated {
					let wasDown = shortcut.keyIsDown
					shortcut.keyIsDown = GetEventKind(event) == UInt32(kEventHotKeyPressed)
					if !wasDown && shortcut.keyIsDown { shortcut.toggle?() }
				}
				return noErr
			}, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
			if status != noErr { return status }
		}
		return RegisterEventHotKey(UInt32(kVK_ANSI_Z), UInt32(optionKey),
			EventHotKeyID(signature: 0x5A4D4147, id: 1), GetApplicationEventTarget(),
			UInt32(kEventHotKeyExclusive), &registration)
	}

	func unregister() {
		if let registration { UnregisterEventHotKey(registration) }
		if let handler { RemoveEventHandler(handler) }
		registration = nil
		handler = nil
		keyIsDown = false
	}
}
