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
}
