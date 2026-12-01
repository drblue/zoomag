import AppKit

public struct LoupeShortcut: Codable, Equatable, Sendable {
	public struct Modifiers: OptionSet, Codable, Sendable {
		public let rawValue: UInt8
		public init(rawValue: UInt8) { self.rawValue = rawValue }
		public static let control = Self(rawValue: 1)
		public static let option = Self(rawValue: 2)
		public static let shift = Self(rawValue: 4)
		public static let command = Self(rawValue: 8)
	}

	public let key: String
	public let modifiers: Modifiers
	public static let standard = Self(key: "z", modifiers: .option)

	public init(key: String, modifiers: Modifiers) {
		self.key = key
		self.modifiers = modifiers
	}

	public var isValid: Bool {
		guard key.unicodeScalars.count == 1, modifiers.rawValue < 16 else { return false }
		return Self.functionNumber(key) != nil || !modifiers.intersection([.command, .option, .control]).isEmpty
	}

	private static func functionNumber(_ key: String) -> Int? {
		guard let value = key.unicodeScalars.first?.value,
			(0xf704...0xf717).contains(value) else { return nil }
		return Int(value - 0xf704) + 1
	}

	private static func keyLabel(_ key: String) -> String {
		if let number = functionNumber(key) { return "F\(number)" }
		switch key {
		case " ": return "Space"
		case "\u{f700}": return "↑"
		case "\u{f701}": return "↓"
		case "\u{f702}": return "←"
		case "\u{f703}": return "→"
		default: return key.uppercased()
		}
	}

	public var label: String {
		(modifiers.contains(.control) ? "⌃" : "") +
		(modifiers.contains(.option) ? "⌥" : "") +
		(modifiers.contains(.shift) ? "⇧" : "") +
		(modifiers.contains(.command) ? "⌘" : "") + Self.keyLabel(key)
	}

	@MainActor public func apply(to item: NSMenuItem) {
		var mask: NSEvent.ModifierFlags = []
		if modifiers.contains(.control) { mask.insert(.control) }
		if modifiers.contains(.option) { mask.insert(.option) }
		if modifiers.contains(.shift) { mask.insert(.shift) }
		if modifiers.contains(.command) { mask.insert(.command) }
		item.keyEquivalent = key
		item.keyEquivalentModifierMask = mask
		item.allowsAutomaticKeyEquivalentLocalization = false
	}
}
