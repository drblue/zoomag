import Foundation

public enum LoupeCommand: String, CaseIterable {
	case toggle, zoomIn, zoomOut, grow, shrink, widen, narrow, taller, shorter

	public var title: String {
		switch self {
		case .toggle: return "Show or hide loupe"
		case .zoomIn: return "Increase Magnification"
		case .zoomOut: return "Decrease Magnification"
		case .grow: return "Increase Loupe Size"
		case .shrink: return "Decrease Loupe Size"
		case .widen: return "Increase Width"
		case .narrow: return "Decrease Width"
		case .taller: return "Increase Height"
		case .shorter: return "Decrease Height"
		}
	}

	public var defaultShortcut: LoupeShortcut {
		let arrow: String
		switch self {
		case .toggle: return .standard
		case .zoomIn, .taller: arrow = "\u{f700}"
		case .zoomOut, .shorter: arrow = "\u{f701}"
		case .grow, .widen: arrow = "\u{f703}"
		case .shrink, .narrow: arrow = "\u{f702}"
		}
		switch self {
		case .widen, .narrow, .taller, .shorter:
			return LoupeShortcut(key: arrow, modifiers: [.control, .option, .shift])
		default:
			return LoupeShortcut(key: arrow, modifiers: [.control, .shift, .command])
		}
	}
}
