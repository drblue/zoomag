import Foundation
import LoupeCore
import XCTest

final class PreferencesTests: XCTestCase {
	func testSizeAndZoomAreIndependentAndSurviveRelaunch() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let settings = LoupePreferences(store: store)
		XCTAssertEqual(settings.zoom, 2.5)
		XCTAssertEqual(settings.size, 720)
		settings.zoom = 4
		XCTAssertEqual(settings.size, 720)
		settings.size = 350
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.zoom, 4)
		XCTAssertEqual(restored.size, 350)
	}
}
