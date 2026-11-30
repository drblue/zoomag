import Combine
import Foundation

public final class LoupePreferences: ObservableObject {
	public static let zoomLevels: [Double] = [1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5]
	public static let sizes = [200, 240, 290, 350, 416, 500, 600, 720, 865, 1040, 1200]

	@Published public var zoom: Double { didSet { store.set(zoom, forKey: "zoom") } }
	@Published public var size: Int { didSet { store.set(size, forKey: "size") } }
	public var shortcut: LoupeShortcut {
		get { shortcut(for: .toggle) }
		set { setShortcut(newValue, for: .toggle) }
	}

	private func storageKey(for command: LoupeCommand) -> String {
		command == .toggle ? "shortcut" : "shortcut." + command.rawValue
	}

	public func shortcut(for command: LoupeCommand) -> LoupeShortcut {
		guard let data = store.data(forKey: storageKey(for: command)),
			let value = try? JSONDecoder().decode(LoupeShortcut.self, from: data),
			value.isValid else { return command.defaultShortcut }
		return value
	}

	public func setShortcut(_ value: LoupeShortcut, for command: LoupeCommand) {
		guard value.isValid, let data = try? JSONEncoder().encode(value) else { return }
		objectWillChange.send()
		store.set(data, forKey: storageKey(for: command))
	}

	public func adjust(_ command: LoupeCommand) {
		switch command {
		case .zoomIn, .zoomOut:
			if let next = step(from: zoom, in: Self.zoomLevels, increasing: command == .zoomIn) { zoom = next }
		case .grow, .shrink:
			if let next = step(from: size, in: Self.sizes, increasing: command == .grow) { size = next }
		case .toggle: break
		}
	}

	private func step<T: Comparable>(from value: T, in levels: [T], increasing: Bool) -> T? {
		increasing ? levels.first { $0 > value } : levels.last { $0 < value }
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
