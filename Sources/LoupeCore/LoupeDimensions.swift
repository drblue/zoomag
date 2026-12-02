import Foundation

public enum LoupeAspect: Codable, Hashable, Sendable {
	case screen, square, fourThree, sixteenNine, twentyOneNine, thirtyTwoNine
	case custom(Double)

	public static let presets: [Self] = [.screen, .square, .fourThree, .sixteenNine, .twentyOneNine, .thirtyTwoNine]

	public var title: String {
		switch self {
		case .screen: return "Match Display"
		case .square: return "1:1"
		case .fourThree: return "4:3"
		case .sixteenNine: return "16:9"
		case .twentyOneNine: return "21:9"
		case .thirtyTwoNine: return "32:9"
		case .custom: return "Custom"
		}
	}

	func ratio(on display: CGSize) -> Double {
		switch self {
		case .screen: return display.width / display.height
		case .square: return 1
		case .fourThree: return 4.0 / 3
		case .sixteenNine: return 16.0 / 9
		case .twentyOneNine: return 21.0 / 9
		case .thirtyTwoNine: return 32.0 / 9
		case let .custom(value): return value
		}
	}
}

public struct LoupeDimensions: Codable, Equatable {
	public var longSide: Double
	public var aspect: LoupeAspect

	public init(longSide: Double, aspect: LoupeAspect = .screen) {
		self.longSide = longSide
		self.aspect = aspect
	}

	public func fitted(to display: CGSize) -> CGSize {
		let ratio = aspect.ratio(on: display)
		let width = min(longSide, longSide * ratio, display.width, display.height * ratio)
		return CGSize(width: width, height: min(display.height, width / ratio))
	}

	mutating func resize(_ command: LoupeCommand, on display: CGSize) {
		// Start at the visible dimensions, even if a smaller screen constrained the loupe.
		let original = fitted(to: display)
		var next = original
		let step = 40.0
		switch command {
		case .widen: next.width = min(original.width + step, display.width, LoupePreferences.maximumSize)
		case .narrow: next.width = min(original.width, max(48, original.width - step))
		case .taller: next.height = min(original.height + step, display.height, LoupePreferences.maximumSize)
		case .shorter: next.height = min(original.height, max(48, original.height - step))
		default: return
		}
		guard next != original else { return }
		longSide = max(next.width, next.height)
		aspect = .custom(next.width / next.height)
	}
}
