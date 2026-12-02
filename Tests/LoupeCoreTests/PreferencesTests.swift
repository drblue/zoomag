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
		XCTAssertEqual(settings.dimensions.longSide, 720)
		settings.zoom = 4
		XCTAssertEqual(settings.dimensions.longSide, 720)
		settings.dimensions.longSide = 350
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.zoom, 4)
		XCTAssertEqual(restored.dimensions.longSide, 350)
	}

	func testLegacySizeAndManualDimensionsSurviveRelaunchAndCanBeReset() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		store.set(720, forKey: "size") // Saved by Zoomag 1.3.2
		let display = CGSize(width: 1920, height: 1080)
		let settings = LoupePreferences(store: store)
		XCTAssertEqual(settings.dimensions.aspect, .screen)
		XCTAssertEqual(settings.dimensions.fitted(to: display), CGSize(width: 720, height: 405))
		settings.adjust(.widen, on: display)
		settings.adjust(.taller, on: display)
		XCTAssertEqual(settings.dimensions.fitted(to: display), CGSize(width: 760, height: 445))
		let restored = LoupePreferences(store: store)
		XCTAssertEqual(restored.dimensions, settings.dimensions)
		XCTAssertEqual(restored.zoom, 2.5)
		restored.adjust(.shorter, on: display)
		restored.adjust(.narrow, on: display)
		XCTAssertEqual(restored.dimensions.fitted(to: display), CGSize(width: 720, height: 405))
		restored.dimensions.aspect = .fourThree
		XCTAssertEqual(restored.dimensions.fitted(to: display), CGSize(width: 720, height: 540))
		restored.dimensions.aspect = .screen
		XCTAssertEqual(restored.dimensions.fitted(to: CGSize(width: 900, height: 1200)), CGSize(width: 540, height: 720))
	}

	func testManualResizeStartsAtVisibleSizeAndPreservesModeAtLimit() throws {
		let suite = "ZoomagTests." + UUID().uuidString
		let store = try XCTUnwrap(UserDefaults(suiteName: suite))
		defer { store.removePersistentDomain(forName: suite) }
		let settings = LoupePreferences(store: store)
		settings.dimensions = LoupeDimensions(longSide: 1200, aspect: .sixteenNine)
		let display = CGSize(width: 800, height: 600)
		settings.adjust(.widen, on: display)
		XCTAssertEqual(settings.dimensions.aspect, .sixteenNine)
		settings.adjust(.shorter, on: display)
		XCTAssertEqual(settings.dimensions.fitted(to: display), CGSize(width: 800, height: 410))
	}
}
