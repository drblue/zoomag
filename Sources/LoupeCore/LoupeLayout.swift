import CoreGraphics

/// AppKit points, with the origin at the bottom left. The source rectangle
/// is relative to the captured display; the window frame is in desktop space.
public struct LoupeLayout: Equatable {
	public let frame: CGRect
	public let source: CGRect

	public init(display: CGRect, pointer: CGPoint, size: CGFloat, zoom: CGFloat) {
		let side = min(size, display.width, display.height)
		let x = min(max(pointer.x - side / 2, display.minX), display.maxX - side)
		let y = min(max(pointer.y - side / 2, display.minY), display.maxY - side)
		frame = CGRect(x: x, y: y, width: side, height: side)
		source = CGRect(
			x: pointer.x - display.minX - (pointer.x - x) / zoom,
			y: pointer.y - display.minY - (pointer.y - y) / zoom,
			width: side / zoom, height: side / zoom
		)
	}
}
