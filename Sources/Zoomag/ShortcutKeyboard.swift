import Carbon
import LoupeCore

/// Logical menu equivalents paired with the physical keys Carbon registers.
struct ShortcutKeyboard {
	let codes: [String: UInt32]

	init() {
		var result: [String: UInt32] = [" ": UInt32(kVK_Space)]
		let functionKeys = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9,
			kVK_F10, kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
		for (index, code) in functionKeys.enumerated() {
			result[String(UnicodeScalar(0xf704 + index)!)] = UInt32(code)
		}
		for (index, code) in [kVK_UpArrow, kVK_DownArrow, kVK_LeftArrow, kVK_RightArrow].enumerated() {
			result[String(UnicodeScalar(0xf700 + index)!)] = UInt32(code)
		}
		let input = TISCopyCurrentASCIICapableKeyboardLayoutInputSource().takeRetainedValue()
		if let property = TISGetInputSourceProperty(input, kTISPropertyUnicodeKeyLayoutData) {
			let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
			withExtendedLifetime(input) {
				let layout = UnsafeRawPointer(CFDataGetBytePtr(data)!).assumingMemoryBound(to: UCKeyboardLayout.self)
				// Printable keys in the main keyboard section; skip return and tab.
				for code in UInt16(0)...50 {
					var deadKey: UInt32 = 0
					var length = 0
					var character: UniChar = 0
					let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), 0,
						UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
						&deadKey, 1, &length, &character)
					guard status == noErr, length == 1, let scalar = UnicodeScalar(character),
						!CharacterSet.controlCharacters.contains(scalar) else { continue }
					let key = String(scalar).lowercased()
					if key.unicodeScalars.count == 1 && result[key] == nil { result[key] = UInt32(code) }
				}
			}
		} else {
			result["z"] = UInt32(kVK_ANSI_Z)
		}
		codes = result
	}

	var keys: [String] {
		codes.keys.sorted { LoupeShortcut.keyLabel($0).localizedStandardCompare(LoupeShortcut.keyLabel($1)) == .orderedAscending }
	}
}
