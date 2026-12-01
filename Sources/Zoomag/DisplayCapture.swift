import AppKit
// ScreenCaptureKit predates Swift concurrency. Stream state and frames stay on the main actor.
@preconcurrency import ScreenCaptureKit

enum CaptureError: LocalizedError {
	case displayUnavailable, loupeUnavailable

	var errorDescription: String? {
		switch self {
		case .displayUnavailable: return "The selected display disconnected. Move the pointer to a connected display and try again."
		case .loupeUnavailable: return "Zoomag could not identify its loupe window. Toggle the loupe again to retry."
		}
	}
}

/// All display filters use the same WindowServer snapshot until the display
/// configuration changes. Crossing screens can reuse an in-flight lookup.
@MainActor
final class CaptureDisplays {
	private var lookup: Task<SCShareableContent, Error>?

	func content() async throws -> SCShareableContent {
		if let lookup { return try await lookup.value }
		let task = Task {
			try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
		}
		lookup = task
		return try await task.value
	}
}

/// One stream per activation/display. Deliver frames on the main queue so the
/// window and its latest buffer change together when the user switches screens.
@MainActor
final class DisplayCapture: NSObject, SCStreamOutput, SCStreamDelegate {
	private var stream: SCStream?
	private var startup: Task<Void, Never>?
	private let onFrame: @MainActor (CVPixelBuffer?) -> Void
	private let onError: @MainActor (Error) -> Void

	init(onFrame: @escaping @MainActor (CVPixelBuffer?) -> Void, onError: @escaping @MainActor (Error) -> Void) {
		self.onFrame = onFrame
		self.onError = onError
	}

	func start(displayID: CGDirectDisplayID, excluding windowNumber: Int, displays: CaptureDisplays) {
		startup = Task { @MainActor in
			do {
				let content = try await displays.content()
				try Task.checkCancellation()
				guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
					throw CaptureError.displayUnavailable
				}
				let filter: SCContentFilter
				if let panel = content.windows.first(where: { $0.windowID == windowNumber }) {
					filter = SCContentFilter(display: display, excludingWindows: [panel])
				} else if let app = content.applications.first(where: { $0.processID == ProcessInfo.processInfo.processIdentifier }) {
					filter = SCContentFilter(display: display, excludingApplications: [app], exceptingWindows: [])
				} else {
					throw CaptureError.loupeUnavailable
				}
				let config = SCStreamConfiguration()
				let scale = CGFloat(filter.pointPixelScale)
				config.width = Int((filter.contentRect.width * scale).rounded())
				config.height = Int((filter.contentRect.height * scale).rounded())
				config.minimumFrameInterval = CMTime(value: 1, timescale: 60)
				config.pixelFormat = kCVPixelFormatType_32BGRA
				config.showsCursor = false
				let candidate = SCStream(filter: filter, configuration: config, delegate: self)
				try candidate.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
				stream = candidate
				try await candidate.startCapture()
			} catch {
				if !Task.isCancelled { onError(error) }
			}
		}
	}

	func stop() {
		let starting = startup
		starting?.cancel()
		startup = nil
		if let stream {
			self.stream = nil
			Task {
				// Stop exactly once, after any in-flight start has finished.
				await starting?.value
				try? await stream.stopCapture()
			}
		}
	}

	nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
		guard sample.isValid,
			let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false)
				as? [[SCStreamFrameInfo: Any]],
			let raw = attachments.first?[.status] as? Int,
			let status = SCFrameStatus(rawValue: raw) else { return }
		// Core Video buffers lack Sendable conformance. This callback and the view
		// both run on .main; assumeIsolated enforces that without enqueueing the buffer.
		nonisolated(unsafe) let image = sample.imageBuffer
		MainActor.assumeIsolated {
			guard stream === self.stream else { return }
			switch status {
			case .started, .complete:
				if let image { onFrame(image) }
			case .blank, .suspended, .stopped: onFrame(nil)
			default: break
			}
		}
	}

	nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
		let id = ObjectIdentifier(stream)
		Task { @MainActor in
			if let stream = self.stream, id == ObjectIdentifier(stream) { onError(error) }
		}
	}
}
