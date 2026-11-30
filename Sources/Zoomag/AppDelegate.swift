import AppKit
import Carbon
import LoupeCore
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
	private let preferences = LoupePreferences()
	private lazy var loupe = Loupe(preferences: preferences)
	private let shortcut = GlobalShortcut()
	let recorder = ShortcutRecorder()
	private var statusItem: NSStatusItem?
	private var settingsWindow: NSWindow?

	@Published private(set) var keyboard = ShortcutKeyboard()
	@Published private(set) var activeShortcut: LoupeShortcut?
	@Published private(set) var shortcutProblem: String?
	@Published private(set) var captureProblem: String?
	@Published private(set) var needsPermission = false
	@Published private(set) var loginStatus = SMAppService.mainApp.status
	@Published private(set) var loginProblem: String?

	func applicationDidFinishLaunching(_ notification: Notification) {
		let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
		self.statusItem = statusItem
		statusItem.button?.image = NSImage(systemSymbolName: "plus.magnifyingglass",
			accessibilityDescription: "Zoomag")
		statusItem.button?.toolTip = "Zoomag"
		let menu = NSMenu()
		menu.delegate = self
		statusItem.menu = menu

		shortcut.toggle = { [weak self] in
			guard let self else { return }
			// Carbon delivers the currently registered combination before AppKit.
			if recorder.isRecording { recorder.cancel() } else { toggleLoupe() }
		}
		loupe.reportError = { [weak self] error in
			self?.showCaptureProblem(error.localizedDescription)
		}
		DistributedNotificationCenter.default().addObserver(self, selector: #selector(keyboardDidChange(_:)),
			name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
		registerShortcut()
		if shortcutProblem != nil { showSettings() }
	}

	func applicationDidChangeScreenParameters(_ notification: Notification) { loupe.displayConfigurationChanged() }
	func applicationDidBecomeActive(_ notification: Notification) { loginStatus = SMAppService.mainApp.status }
	func applicationWillTerminate(_ notification: Notification) {
		recorder.cancel()
		loupe.hide()
		DistributedNotificationCenter.default().removeObserver(self)
		shortcut.unregister()
	}

	@objc private func keyboardDidChange(_ notification: Notification) {
		recorder.cancel()
		keyboard = ShortcutKeyboard()
		registerShortcut()
	}

	func registerShortcut() {
		shortcutProblem = activateShortcut(preferences.shortcut)
		if shortcutProblem != nil {
			// A layout change may leave the old physical key bound to a different character.
			shortcut.unregister()
			activeShortcut = nil
			statusItem?.button?.toolTip = "Zoomag"
		}
	}

	func recordShortcut() {
		guard let settingsWindow else { return }
		recorder.begin(in: settingsWindow, keyboard: keyboard, save: saveShortcut)
	}

	func saveShortcut(_ value: LoupeShortcut) -> String? {
		if let error = activateShortcut(value) { return error }
		preferences.shortcut = value
		shortcutProblem = nil
		return nil
	}

	private func activateShortcut(_ value: LoupeShortcut) -> String? {
		guard value.isValid, let code = keyboard.codes[value.key] else {
			return "Choose a shortcut available on this keyboard layout."
		}
		let status = shortcut.register(value, code: code)
		switch status {
		case noErr:
			activeShortcut = value
			statusItem?.button?.toolTip = "Zoomag — " + value.label
			return nil
		case OSStatus(eventHotKeyExistsErr):
			return value.label + " is in use. Choose another shortcut or release it in the other app and retry."
		default:
			return "Could not register " + value.label + " (error " + String(status) + "). Choose another shortcut or retry."
		}
	}

	func menuNeedsUpdate(_ menu: NSMenu) {
		menu.removeAllItems()
		let toggle = addItem(loupe.isActive ? "Hide Loupe" : "Show Loupe", action: #selector(toggleLoupe), to: menu)
		activeShortcut?.apply(to: toggle)
		if shortcutProblem != nil {
			addItem("Configure Shortcut…", action: #selector(showSettings), to: menu)
		}
		menu.addItem(.separator())
		let zoomMenu = NSMenu()
		for value in LoupePreferences.zoomLevels {
			let item = addItem("\(Int(value * 100))%", action: #selector(selectZoom), to: zoomMenu)
			item.representedObject = value
			item.state = preferences.zoom == value ? .on : .off
		}
		menu.addItem(withTitle: "Magnification", action: nil, keyEquivalent: "").submenu = zoomMenu
		let sizeMenu = NSMenu()
		for size in LoupePreferences.sizes {
			let item = addItem("\(size) pt", action: #selector(selectSize), to: sizeMenu)
			item.representedObject = size
			item.state = preferences.size == size ? .on : .off
		}
		menu.addItem(withTitle: "Loupe Size", action: nil, keyEquivalent: "").submenu = sizeMenu
		menu.addItem(.separator())
		addItem("Settings…", action: #selector(showSettings), to: menu)
		addItem("Quit Zoomag", action: #selector(quit), to: menu)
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
		if let size = sender.representedObject as? Int { preferences.size = size }
	}

	@objc func toggleLoupe() {
		if loupe.isActive { loupe.hide(); return }
		guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
			showCaptureProblem("Allow Zoomag in Screen Recording settings, then retry. If Quit & Reopen closes the app, open Zoomag from Applications to finish setup.")
			return
		}
		captureProblem = nil
		needsPermission = false
		loupe.show()
	}

	private func showCaptureProblem(_ message: String) {
		needsPermission = !CGPreflightScreenCaptureAccess()
		captureProblem = message
		showSettings()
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
		NSApp.activate(ignoringOtherApps: true)
		settingsWindow?.makeKeyAndOrderFront(nil)
	}

	@objc private func quit() { NSApp.terminate(nil) }
}
