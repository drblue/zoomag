import AppKit
import CoreImage
import LoupeCore

private final class LoupePanel: NSPanel {
	override var canBecomeKey: Bool { false }
	override var canBecomeMain: Bool { false }

	// The loupe can cover the menu bar, including on secondary screens.
	override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

private final class LoupeView: NSView {
	private let context = CIContext(options: [.cacheIntermediates: false])
	var buffer: CVPixelBuffer? { didSet { needsDisplay = true } }
	var source: CGRect = .zero
	var displaySize: CGSize = .zero
	var border: LoupeBorder?

	override func draw(_ dirtyRect: NSRect) {
		guard let cg = NSGraphicsContext.current?.cgContext else { return }
		cg.clear(bounds)
		guard let buffer, let border, !source.isEmpty, displaySize.width > 0, displaySize.height > 0 else { return }
		let image = CIImage(cvPixelBuffer: buffer)
		let pixels = source.applying(CGAffineTransform(
			scaleX: image.extent.width / displaySize.width,
			y: image.extent.height / displaySize.height
		))
		// Read whole pixels, then draw the fractional crop at its exact offset
		// so the magnified target stays aligned with the real pointer hotspot.
		let crop = pixels.integral.intersection(image.extent)
		guard !crop.isEmpty, let tile = context.createCGImage(image, from: crop) else { return }
		let sx = bounds.width / pixels.width
		let sy = bounds.height / pixels.height
		let destination = CGRect(x: (crop.minX - pixels.minX) * sx, y: (crop.minY - pixels.minY) * sy,
			width: crop.width * sx, height: crop.height * sy)
		let outline = border.outline
		cg.saveGState()
		cg.addPath(outline)
		cg.clip()
		cg.interpolationQuality = .high
		cg.draw(tile, in: destination)
		cg.restoreGState()
		border.draw(in: cg)
	}
}

@MainActor
final class Loupe {
	private let panel = LoupePanel(contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
		styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
	private let view = LoupeView()
	private let preferences: LoupePreferences
	private var displays = CaptureDisplays()
	private var capture: DisplayCapture?
	private var displayID: CGDirectDisplayID?
	private var timer: Timer?
	var isActive: Bool { timer != nil }
	var visibilityChanged: ((Bool) -> Void)?

	private func displayFrame(_ buffer: CVPixelBuffer?) {
		let wasVisible = view.buffer != nil
		view.buffer = buffer
		if wasVisible != (buffer != nil) { visibilityChanged?(buffer != nil) }
	}

	var reportError: ((Error) -> Void)?

	init(preferences: LoupePreferences) {
		self.preferences = preferences
		panel.backgroundColor = .clear
		panel.isOpaque = false
		panel.hasShadow = false
		panel.ignoresMouseEvents = true
		panel.hidesOnDeactivate = false
		panel.animationBehavior = .none
		panel.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
		panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
		panel.contentView = view
	}

	func show() {
		guard !isActive else { return }
		let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in
			MainActor.assumeIsolated { self?.trackPointer() }
		}
		self.timer = timer
		RunLoop.main.add(timer, forMode: .common)
		trackPointer()
	}

	func hide() {
		timer?.invalidate()
		timer = nil
		resetCapture()
	}

	func displayConfigurationChanged() {
		displays = CaptureDisplays()
		resetCapture()
	}

	private func resetCapture() {
		capture?.stop()
		capture = nil
		displayID = nil
		displayFrame(nil)
		panel.orderOut(nil)
	}

	func adjust(_ command: LoupeCommand) {
		guard let screen = Self.screen(at: NSEvent.mouseLocation) else { return }
		preferences.adjust(command, on: screen.frame.size)
	}

	private static func screen(at pointer: CGPoint) -> NSScreen? {
		NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) }
	}

	private func trackPointer() {
		let pointer = NSEvent.mouseLocation
		guard let screen = Self.screen(at: pointer),
			let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else {
			if displayID != nil { resetCapture() }
			return
		}
		let layout = LoupeLayout(display: screen.frame, pointer: pointer,
			dimensions: preferences.dimensions, zoom: preferences.zoom)
		if panel.frame != layout.frame { panel.setFrame(layout.frame, display: false) }
		let border = LoupeBorder(frame: layout.frame, display: screen.frame)
		if view.source != layout.source || view.displaySize != screen.frame.size || view.border != border {
			view.border = border
			view.source = layout.source
			view.displaySize = screen.frame.size
			view.needsDisplay = true
		}
		guard displayID != id else { return }
		resetCapture()
		displayID = id
		// Register the transparent panel with WindowServer before asking for
		// shareable content, allowing the stream to exclude this exact window.
		view.displayIfNeeded()
		panel.orderFrontRegardless()
		let capture = DisplayCapture(onFrame: { [weak self] in self?.displayFrame($0) },
			onError: { [weak self] error in
				self?.hide()
				self?.displays = CaptureDisplays()
				self?.reportError?(error)
			})
		self.capture = capture
		capture.start(displayID: id, excluding: panel.windowNumber, displays: displays)
	}
}
