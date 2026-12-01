import CoreGraphics

struct LoupeBorder: Equatable {
	private let bounds: CGRect
	private let width: CGFloat
	private static let radius: CGFloat = 10

	init(frame: CGRect, display: CGRect) {
		// AppKit draws in points. At 2x the same rim uses twice as many pixels.
		let shortSide = min(display.width, display.height)
		width = min(5, max(3, (shortSide / 300).rounded()))

		// Push the rounded outline beyond any flush edge so even the last
		// clickable pixel of the display can show the magnified content.
		let extra = Self.radius + width
		let left: CGFloat = frame.minX <= display.minX ? extra : 0
		let bottom: CGFloat = frame.minY <= display.minY ? extra : 0
		let right: CGFloat = frame.maxX >= display.maxX ? extra : 0
		let top: CGFloat = frame.maxY >= display.maxY ? extra : 0
		bounds = CGRect(x: -left, y: -bottom,
			width: frame.width + left + right, height: frame.height + bottom + top)
	}

	private func path(inset: CGFloat) -> CGPath {
		CGPath(roundedRect: bounds.insetBy(dx: inset, dy: inset),
			cornerWidth: Self.radius - inset, cornerHeight: Self.radius - inset, transform: nil)
	}

	var outline: CGPath { path(inset: 0) }

	func draw(in context: CGContext) {
		// Keep both bands within the width budget, including the dark outer
		// edge that separates the white rim from a light desktop.
		let seam = path(inset: 1)
		context.addPath(outline)
		context.addPath(seam)
		context.setFillColor(gray: 0, alpha: 0.6)
		context.fillPath(using: .evenOdd)
		context.addPath(seam)
		context.addPath(path(inset: width))
		context.setFillColor(gray: 1, alpha: 0.94)
		context.fillPath(using: .evenOdd)
	}
}
