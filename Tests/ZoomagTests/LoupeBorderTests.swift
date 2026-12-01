import CoreGraphics
import XCTest
@testable import Zoomag

final class LoupeBorderTests: XCTestCase {
	func testRenderedBandsAtStandardAndRetinaScale() throws {
		for scale in [1, 2] {
			for (height, width) in [(720, 3), (1080, 4), (2160, 5)] {
				let display = CGRect(x: 0, y: 0, width: 3840, height: height)
				for x in [0, 100] {
					let frame = CGRect(x: x, y: 100, width: 200, height: 200)
					let border = LoupeBorder(frame: frame, display: display)
					let side = 200 * scale
					let context = try XCTUnwrap(CGContext(data: nil, width: side, height: side,
						bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(),
						bitmapInfo: CGImageAlphaInfo.none.rawValue))
					context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
					context.setFillColor(gray: 0.5, alpha: 1)
					context.fill(CGRect(origin: .zero, size: frame.size))
					border.draw(in: context)
					let row = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
						.advanced(by: side / 2 * context.bytesPerRow)
					let background = row[side / 2]
					// Count pixels from the free right edge toward the untouched content.
					for offset in 0..<scale { XCTAssertLessThan(row[side - 1 - offset], background) }
					for offset in scale..<(width * scale) { XCTAssertGreaterThan(row[side - 1 - offset], background) }
					XCTAssertEqual(row[side - 1 - width * scale], background)
					if x == 0 { XCTAssertEqual(row[0], background) }
				}
			}
		}
	}
}
