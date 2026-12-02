import CoreGraphics

/// AppKit points, with the origin at the bottom left. The source rectangle
/// is relative to the captured display; the window frame is in desktop space.
public struct LoupeLayout: Equatable {
	public let frame: CGRect
	public let source: CGRect

	public init(display: CGRect, pointer: CGPoint, dimensions: LoupeDimensions, zoom: CGFloat) {
		let size = dimensions.fitted(to: display.size)
		let x = min(max(pointer.x - size.width / 2, display.minX), display.maxX - size.width)
		let y = min(max(pointer.y - size.height / 2, display.minY), display.maxY - size.height)
		frame = CGRect(x: x, y: y, width: size.width, height: size.height)
		source = CGRect(
			x: pointer.x - display.minX - (pointer.x - x) / zoom,
			y: pointer.y - display.minY - (pointer.y - y) / zoom,
			width: size.width / zoom, height: size.height / zoom
		)
	}
}
