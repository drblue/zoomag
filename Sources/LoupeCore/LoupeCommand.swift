import Foundation

public enum LoupeCommand: String, CaseIterable {
	case toggle, zoomIn, zoomOut, grow, shrink

	public var title: String {
		switch self {
		case .toggle: return "Show or hide loupe"
		case .zoomIn: return "Increase Magnification"
		case .zoomOut: return "Decrease Magnification"
		case .grow: return "Increase Loupe Size"
		case .shrink: return "Decrease Loupe Size"
		}
	}

	public var defaultShortcut: LoupeShortcut {
		let arrow: String
		switch self {
		case .toggle: return .standard
		case .zoomIn: arrow = "\u{f700}"
		case .zoomOut: arrow = "\u{f701}"
		case .grow: arrow = "\u{f703}"
		case .shrink: arrow = "\u{f702}"
		}
		return LoupeShortcut(key: arrow, modifiers: [.control, .shift, .command])
	}
}
