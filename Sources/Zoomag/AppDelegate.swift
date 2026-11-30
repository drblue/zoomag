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
	private var statusItem: NSStatusItem?
	private var settingsWindow: NSWindow?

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
		statusItem.button?.toolTip = "Zoomag — Option+Z"
		let menu = NSMenu()
		menu.delegate = self
		statusItem.menu = menu

		shortcut.toggle = { [weak self] in self?.toggleLoupe() }
		loupe.reportError = { [weak self] error in
			self?.showCaptureProblem(error.localizedDescription)
		}
		DistributedNotificationCenter.default().addObserver(self, selector: #selector(registerShortcut),
			name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
		registerShortcut()
		if shortcutProblem != nil { showSettings() }
	}

	func applicationDidChangeScreenParameters(_ notification: Notification) { loupe.displayConfigurationChanged() }
	func applicationDidBecomeActive(_ notification: Notification) { loginStatus = SMAppService.mainApp.status }
	func applicationWillTerminate(_ notification: Notification) {
		loupe.hide()
		DistributedNotificationCenter.default().removeObserver(self)
		shortcut.unregister()
	}

	@objc func registerShortcut() {
		let status = shortcut.register()
		switch status {
		case noErr: shortcutProblem = nil
		case OSStatus(eventHotKeyExistsErr):
			shortcutProblem = "Option+Z is in use. Quit Zoom It or release Option+Z in the other app, then retry."
		default:
			shortcutProblem = "Zoomag could not register Option+Z (error \(status)). Release the shortcut in any other app and retry."
		}
	}

	func menuNeedsUpdate(_ menu: NSMenu) {
		menu.removeAllItems()
		addItem(loupe.isActive ? "Hide Loupe" : "Show Loupe", action: #selector(toggleLoupe), to: menu)
		if shortcutProblem != nil {
			addItem("Resolve Option+Z Conflict…", action: #selector(showSettings), to: menu)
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
			showCaptureProblem("Allow Zoomag to capture the teaching display in System Settings, then retry. If macOS asks, quit and reopen Zoomag.")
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
			let content = NSHostingController(rootView: SettingsView(app: self, preferences: preferences))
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
