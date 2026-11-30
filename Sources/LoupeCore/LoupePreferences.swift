import Combine
import Foundation

public final class LoupePreferences: ObservableObject {
	public static let zoomLevels: [Double] = [1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5]
	public static let sizes = [200, 240, 290, 350, 416, 500, 600, 720, 865, 1040, 1200]

	@Published public var zoom: Double { didSet { store.set(zoom, forKey: "zoom") } }
	@Published public var size: Int { didSet { store.set(size, forKey: "size") } }
	public var shortcut: LoupeShortcut {
		get {
			guard let data = store.data(forKey: "shortcut"),
				let value = try? JSONDecoder().decode(LoupeShortcut.self, from: data),
				value.isValid else { return .standard }
			return value
		}
		set {
			if newValue.isValid { store.set(try? JSONEncoder().encode(newValue), forKey: "shortcut") }
		}
	}
	private let store: UserDefaults

	public init(store: UserDefaults = .standard) {
		self.store = store
		let zoom = store.double(forKey: "zoom")
		let size = store.integer(forKey: "size")
		self.zoom = Self.zoomLevels.contains(zoom) ? zoom : 2.5
		self.size = Self.sizes.contains(size) ? size : 720
	}
}
