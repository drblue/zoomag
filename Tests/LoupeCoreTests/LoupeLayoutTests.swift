import CoreGraphics
import XCTest
import LoupeCore

final class LoupeLayoutTests: XCTestCase {
	func testPointerStaysOnItsTargetNearTopRightOfOffsetDisplay() {
		let layout = LoupeLayout(
			display: CGRect(x: -1600, y: 120, width: 1600, height: 900),
			pointer: CGPoint(x: -20, y: 1010), size: 720, zoom: 2.5
		)
		XCTAssertEqual(layout.frame, CGRect(x: -720, y: 300, width: 720, height: 720))
		// In the loupe the pointer is 700 pt from the left and 710 pt from the bottom.
		// At 2.5x this corresponds to 280 and 284 source points.
		XCTAssertEqual(layout.source, CGRect(x: 1300, y: 606, width: 288, height: 288))
	}

	func testLargestLoupeFitsAtEveryEdgeAndKeepsPointerAligned() {
		let display = CGRect(x: 150, y: -900, width: 1400, height: 900)
		for x in [150.0, 151, 850, 1549, 1550] {
			for y in [-900.0, -899, -450, -1, 0] {
				let pointer = CGPoint(x: x, y: y)
				let layout = LoupeLayout(display: display, pointer: pointer, size: 1200, zoom: 5)
				XCTAssertTrue(display.contains(layout.frame))
				XCTAssertTrue(CGRect(origin: .zero, size: display.size).contains(layout.source))
				XCTAssertEqual(layout.frame.width, 900)
				let targetX = x - display.minX - layout.source.minX
				let targetY = y - display.minY - layout.source.minY
				XCTAssertEqual(layout.frame.minX + 5 * targetX, x, accuracy: 0.00001)
				XCTAssertEqual(layout.frame.minY + 5 * targetY, y, accuracy: 0.00001)
			}
		}
	}
}
