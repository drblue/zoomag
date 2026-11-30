import Carbon

/// Register only Option+Z. Carbon hot keys do not monitor other keystrokes.
@MainActor
final class GlobalShortcut {
	private var registration: EventHotKeyRef?
	private var handler: EventHandlerRef?
	private static let identifier = EventHotKeyID(signature: 0x5A4D4147, id: 1) // ZMAG
	private var registeredCode: UInt32?
	private var keyIsDown = false
	var toggle: (() -> Void)?

	func register() -> OSStatus {
		let code = Self.zKeyCode()
		if registration != nil && code == registeredCode { return noErr }
		if registration != nil { unregister() }
		if handler == nil {
			let events = [UInt32(kEventHotKeyPressed), UInt32(kEventHotKeyReleased)].map {
				EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: $0)
			}
			let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
				guard let event, let context else { return OSStatus(eventNotHandledErr) }
				var id = EventHotKeyID()
				let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
					EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
				guard status == noErr, id.signature == GlobalShortcut.identifier.signature, id.id == GlobalShortcut.identifier.id else {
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
		registeredCode = code
		return RegisterEventHotKey(code, UInt32(optionKey),
			Self.identifier, GetApplicationEventTarget(),
			UInt32(kEventHotKeyExclusive), &registration)
	}

	/// Resolve the printed Z key (including QWERTZ and AZERTY). For input
	/// methods, use the underlying ASCII keyboard layout.
	private static func zKeyCode() -> UInt32 {
		let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource().takeRetainedValue()
		guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
		else { return UInt32(kVK_ANSI_Z) }
		let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
		return withExtendedLifetime(source) {
			let layout = UnsafeRawPointer(CFDataGetBytePtr(data)!).assumingMemoryBound(to: UCKeyboardLayout.self)
			for code in UInt16(0)..<128 {
				var deadKey: UInt32 = 0
				var length = 0
				var character: UniChar = 0
				let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), 0,
					UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
					&deadKey, 1, &length, &character)
				if status == noErr && length == 1 && (character == 122 || character == 90) {
					return UInt32(code)
				}
			}
			return UInt32(kVK_ANSI_Z)
		}
	}

	func unregister() {
		if let registration { UnregisterEventHotKey(registration) }
		if let handler { RemoveEventHandler(handler) }
		registration = nil
		handler = nil
		keyIsDown = false
	}
}
