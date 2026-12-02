import Combine
import Foundation

public final class LoupePreferences: ObservableObject {
	public static let zoomLevels: [Double] = [1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5]
	public static let maximumSize = 1200.0
	public static let sizes: [Double] = [200, 240, 290, 350, 416, 500, 600, 720, 865, 1040, maximumSize]

	@Published public var zoom: Double { didSet { store.set(zoom, forKey: "zoom") } }
	@Published public var dimensions: LoupeDimensions {
		didSet {
			if let data = try? JSONEncoder().encode(dimensions) { store.set(data, forKey: "dimensions") }
		}
	}

	public var sizeChoices: [Double] {
		Self.sizes.contains(dimensions.longSide) ? Self.sizes : (Self.sizes + [dimensions.longSide]).sorted()
	}

	public var aspectChoices: [LoupeAspect] {
		if case .custom = dimensions.aspect { return LoupeAspect.presets + [dimensions.aspect] }
		return LoupeAspect.presets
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

	public func adjust(_ command: LoupeCommand, on display: CGSize) {
		switch command {
		case .zoomIn, .zoomOut:
			if let next = step(from: zoom, in: Self.zoomLevels, increasing: command == .zoomIn) { zoom = next }
		case .grow, .shrink:
			if let next = step(from: dimensions.longSide, in: Self.sizes, increasing: command == .grow) { dimensions.longSide = next }
		case .widen, .narrow, .taller, .shorter:
			dimensions.resize(command, on: display)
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
		let size = store.double(forKey: "size")
		self.zoom = Self.zoomLevels.contains(zoom) ? zoom : 2.5
		if let data = store.data(forKey: "dimensions"),
			let saved = try? JSONDecoder().decode(LoupeDimensions.self, from: data),
			saved.longSide > 0, saved.longSide <= Self.maximumSize,
			saved.aspect.ratio(on: CGSize(width: 1, height: 1)) > 0 {
			dimensions = saved
		} else {
			dimensions = LoupeDimensions(longSide: Self.sizes.contains(size) ? size : 720)
		}
	}
}
