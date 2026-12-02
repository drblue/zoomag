import AppKit
import Carbon
import LoupeCore
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
	private let preferences: LoupePreferences
	private lazy var loupe = Loupe(preferences: preferences)
	private let shortcuts = Dictionary(uniqueKeysWithValues: LoupeCommand.allCases.map { ($0, GlobalShortcut()) })
	private var loupeVisible = false
	private(set) var recordingCommand: LoupeCommand = .toggle
	let recorder = ShortcutRecorder()
	private var statusItem: NSStatusItem?
	private var settingsWindow: NSWindow?

	private var keyboard = ShortcutKeyboard()
	@Published private(set) var shortcutProblems: [LoupeCommand: String] = [:]
	@Published private(set) var captureProblem: String?
	@Published private(set) var needsPermission = false
	@Published private(set) var loginStatus = SMAppService.mainApp.status
	@Published private(set) var loginProblem: String?

	init(preferences: LoupePreferences = LoupePreferences()) {
		self.preferences = preferences
	}

	func applicationDidFinishLaunching(_ notification: Notification) {
		let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
		self.statusItem = statusItem
		updateStatusButton()
		let menu = NSMenu()
		menu.delegate = self
		statusItem.menu = menu

		loupe.visibilityChanged = { [weak self] in self?.setLoupeVisible($0) }
		loupe.reportError = { [weak self] error in
			self?.reportCaptureProblem(error.localizedDescription)
		}
		DistributedNotificationCenter.default().addObserver(self, selector: #selector(keyboardDidChange(_:)),
			name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
		refreshShortcuts()
		if shortcutProblems[.toggle] != nil { showSettings() }
	}

	func applicationDidChangeScreenParameters(_ notification: Notification) { loupe.displayConfigurationChanged() }
	func applicationDidBecomeActive(_ notification: Notification) { loginStatus = SMAppService.mainApp.status }
	func applicationWillTerminate(_ notification: Notification) {
		recorder.cancel()
		loupe.hide()
		DistributedNotificationCenter.default().removeObserver(self)
		for shortcut in shortcuts.values { shortcut.unregister() }
	}

	@objc private func keyboardDidChange(_ notification: Notification) {
		recorder.cancel()
		// Two logical shortcuts can swap physical keys when the layout changes.
		for shortcut in shortcuts.values { shortcut.unregister() }
		keyboard = ShortcutKeyboard()
		refreshShortcuts()
	}

	func setLoupeVisible(_ visible: Bool) {
		guard loupeVisible != visible else { return }
		loupeVisible = visible
		for command in LoupeCommand.allCases where command != .toggle {
			refresh(command)
		}
	}

	func refreshShortcuts() {
		for command in LoupeCommand.allCases { refresh(command) }
	}

	private func refresh(_ command: LoupeCommand) {
		guard command == .toggle || loupeVisible else {
			shortcuts[command]?.unregister()
			return
		}
		retryShortcut(for: command)
	}

	func retryShortcut(for command: LoupeCommand) {
		let value = preferences.shortcut(for: command)
		shortcutProblems[command] = registerOrCheck(value, for: command)
		updateStatusButton()
	}

	private func updateStatusButton() {
		guard let button = statusItem?.button else { return }
		let warning = captureProblem ?? LoupeCommand.allCases.compactMap { shortcutProblems[$0] }.first
		button.image = NSImage(systemSymbolName: warning == nil ? "plus.magnifyingglass" : "exclamationmark.triangle",
			accessibilityDescription: warning.map { "Zoomag: " + $0 } ?? "Zoomag")
		button.toolTip = warning ?? shortcuts[.toggle]?.active.map { "Zoomag — " + $0.label } ?? "Zoomag"
	}

	func recordShortcut(for command: LoupeCommand) {
		guard let settingsWindow else { return }
		recordingCommand = command
		recorder.begin(in: settingsWindow, keyboard: keyboard) { [weak self] value in
			self?.saveShortcut(value, for: command)
		}
	}

	func saveShortcut(_ value: LoupeShortcut, for command: LoupeCommand) -> String? {
		if let other = LoupeCommand.allCases.first(where: { $0 != command && preferences.shortcut(for: $0) == value }) {
			return value.label + " is assigned to “" + other.title + "”."
		}
		if let error = registerOrCheck(value, for: command) { return error }
		preferences.setShortcut(value, for: command)
		shortcutProblems[command] = nil
		// An older installation can already use an adjustment default for its toggle.
		// Once that toggle changes, retry any previously blocked adjustment.
		for other in LoupeCommand.allCases where other != command && shortcutProblems[other] != nil {
			retryShortcut(for: other)
		}
		updateStatusButton()
		return nil
	}

	private func registerOrCheck(_ value: LoupeShortcut, for command: LoupeCommand) -> String? {
		if command != .toggle && preferences.shortcut(for: .toggle) == value {
			return value.label + " is assigned to “" + LoupeCommand.toggle.title + "”."
		}
		guard value.isValid, let code = keyboard.codes[value.key], let shortcut = shortcuts[command] else {
			return "Choose a shortcut available on this keyboard layout."
		}
		shortcut.onPress = { [weak self] in
			guard let self else { return }
			if recorder.isRecording {
				if recordingCommand == command { recorder.cancel() }
				else { recorder.reject("That shortcut is assigned to “" + command.title + "”.") }
			} else if command == .toggle {
				toggleLoupe()
			} else if loupeVisible {
				loupe.adjust(command)
			}
		}
		// Probe a dormant binding without leaving it registered outside a lesson.
		defer { if command != .toggle && !loupeVisible { shortcut.unregister() } }
		let status = shortcut.register(value, code: code)
		switch status {
		case noErr: return nil
		case OSStatus(eventHotKeyExistsErr):
			return value.label + " is in use. Choose another shortcut or release it in the other app and retry."
		default:
			return "Could not register " + value.label + " (error " + String(status) + "). Choose another shortcut or retry."
		}
	}

	func menuNeedsUpdate(_ menu: NSMenu) {
		menu.removeAllItems()
		let toggle = addItem(loupe.isActive ? "Hide Loupe" : "Show Loupe", action: #selector(toggleLoupe), to: menu)
		shortcuts[.toggle]?.active?.apply(to: toggle)
		if captureProblem != nil {
			addItem("Screen Capture Settings…", action: #selector(showSettings), to: menu)
		}
		if !shortcutProblems.isEmpty {
			addItem("Configure Shortcut…", action: #selector(showSettings), to: menu)
		}
		menu.addItem(.separator())
		let zoomMenu = adjustmentMenu([.zoomIn, .zoomOut])
		for value in LoupePreferences.zoomLevels {
			let item = addItem("\(Int(value * 100))%", action: #selector(selectZoom), to: zoomMenu)
			item.representedObject = value
			item.state = preferences.zoom == value ? .on : .off
		}
		menu.addItem(withTitle: "Magnification", action: nil, keyEquivalent: "").submenu = zoomMenu
		let sizeMenu = adjustmentMenu([.grow, .shrink])
		for size in preferences.sizeChoices {
			let item = addItem("\(size.formatted(.number.precision(.fractionLength(0...1)))) pt", action: #selector(selectSize), to: sizeMenu)
			item.representedObject = size
			item.state = preferences.dimensions.longSide == size ? .on : .off
		}
		menu.addItem(withTitle: "Loupe Size", action: nil, keyEquivalent: "").submenu = sizeMenu
		let aspectMenu = adjustmentMenu([.widen, .narrow, .taller, .shorter])
		for aspect in preferences.aspectChoices {
			let item = addItem(aspect.title, action: #selector(selectAspect), to: aspectMenu)
			item.representedObject = aspect
			item.state = preferences.dimensions.aspect == aspect ? .on : .off
		}
		menu.addItem(withTitle: "Aspect Ratio", action: nil, keyEquivalent: "").submenu = aspectMenu
		menu.addItem(.separator())
		addItem("Settings…", action: #selector(showSettings), to: menu)
		addItem("Quit Zoomag", action: #selector(quit), to: menu)
	}

	private func adjustmentMenu(_ commands: [LoupeCommand]) -> NSMenu {
		let menu = NSMenu()
		menu.autoenablesItems = false
		for command in commands {
			let item = addItem(command.title, action: #selector(adjustLoupe), to: menu)
			item.representedObject = command.rawValue
			item.isEnabled = loupeVisible
			shortcuts[command]?.active?.apply(to: item)
		}
		menu.addItem(.separator())
		return menu
	}

	@objc private func adjustLoupe(_ sender: NSMenuItem) {
		guard loupeVisible, let raw = sender.representedObject as? String,
			let command = LoupeCommand(rawValue: raw) else { return }
		loupe.adjust(command)
	}

	@discardableResult
	private func addItem(_ title: String, action: Selector, to menu: NSMenu) -> NSMenuItem {
		let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
		item.target = self
		return item
	}

	@objc private func selectZoom(_ sender: NSMenuItem) {
		if let value = sender.representedObject as? Double { preferences.zoom = value }
	}

	@objc private func selectSize(_ sender: NSMenuItem) {
		if let size = sender.representedObject as? Double { preferences.dimensions.longSide = size }
	}

	@objc private func selectAspect(_ sender: NSMenuItem) {
		if let aspect = sender.representedObject as? LoupeAspect { preferences.dimensions.aspect = aspect }
	}

	@objc func toggleLoupe() {
		if loupe.isActive { loupe.hide(); return }
		guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
			reportCaptureProblem("Allow Zoomag in Screen Recording settings, then retry. If Quit & Reopen closes the app, open Zoomag from Applications to finish setup.")
			showSettings()
			return
		}
		captureProblem = nil
		needsPermission = false
		updateStatusButton()
		loupe.show()
	}

	func reportCaptureProblem(_ message: String) {
		needsPermission = !CGPreflightScreenCaptureAccess()
		captureProblem = message
		updateStatusButton()
	}

	func openPrivacySettings() {
		if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
			NSWorkspace.shared.open(url)
		}
	}

	func setStartAtLogin(_ enabled: Bool) {
		do {
			if enabled { try SMAppService.mainApp.register() }
			else { try SMAppService.mainApp.unregister() }
			loginProblem = nil
		} catch {
			loginProblem = "Open Zoomag from Applications and try again. \(error.localizedDescription)"
		}
		loginStatus = SMAppService.mainApp.status
	}

	@objc private func showSettings() {
		if settingsWindow == nil {
			let content = NSHostingController(rootView: SettingsView(app: self, preferences: preferences, recorder: recorder))
			content.sizingOptions = [.preferredContentSize]
			let window = NSWindow(contentViewController: content)
			window.styleMask = [.titled, .closable]
			window.title = "Zoomag Settings"
			window.isReleasedWhenClosed = false
			window.center()
			settingsWindow = window
		}
		loginStatus = SMAppService.mainApp.status
		NSApp.activate()
		settingsWindow?.makeKeyAndOrderFront(nil)
	}

	@objc private func quit() { NSApp.terminate(nil) }
}
