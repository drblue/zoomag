import SwiftUI
import LoupeCore
import ServiceManagement

struct SettingsView: View {
	@ObservedObject var app: AppDelegate
	@ObservedObject var preferences: LoupePreferences
	@ObservedObject var recorder: ShortcutRecorder
	@State private var restoreError: String?

	var body: some View {
		Form {
			Section("Loupe") {
				Picker("Magnification", selection: $preferences.zoom) {
					ForEach(LoupePreferences.zoomLevels, id: \.self) { zoom in
						Text("\(Int(zoom * 100))%").tag(zoom)
					}
				}
				Picker("Size", selection: $preferences.size) {
					ForEach(LoupePreferences.sizes, id: \.self) { size in
						Text("\(size) pt").tag(size)
					}
				}
				shortcutRow(.toggle)
			}
			Section("While the loupe is visible") {
				ForEach(LoupeCommand.allCases.filter { $0 != .toggle }, id: \.self) { command in
					shortcutRow(command)
				}
			}
			if let error = recorder.error ?? restoreError {
				Text(error).font(.callout)
			} else if recorder.isRecording {
				Text("Press Escape to cancel.").font(.callout)
			}
			Section {
				Toggle("Start at Login", isOn: Binding(
					get: { [.enabled, .requiresApproval].contains(app.loginStatus) },
					set: { app.setStartAtLogin($0) }
				))
				if app.loginStatus == .requiresApproval {
					Text("Allow Zoomag in Login Items to start it when you sign in.")
					Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
				}
				if let problem = app.loginProblem { Text(problem) }
			}
			if let problem = app.captureProblem {
				Section("Screen capture") {
					Text(problem)
					if app.needsPermission {
						Button("Open Screen Recording Settings") { app.openPrivacySettings() }
					}
					Button("Try Loupe Again") { app.toggleLoupe() }
				}
			}
		}
		.formStyle(.grouped)
		.frame(width: 420)
		.fixedSize(horizontal: false, vertical: true)
	}

	@ViewBuilder
	private func shortcutRow(_ command: LoupeCommand) -> some View {
		let value = preferences.shortcut(for: command)
		let prompt = app.recordingCommand == command ? recorder.prompt : nil
		LabeledContent(command.title) {
			Button(prompt ?? value.label) {
				restoreError = nil
				app.recordShortcut(for: command)
			}
			.accessibilityLabel("Change shortcut for " + command.title)
			.accessibilityValue(prompt ?? value.label)
			.help("Click and press a shortcut. Press Escape to cancel.")
			.contextMenu {
				Button("Restore Default (" + command.defaultShortcut.label + ")") {
					recorder.cancel()
					restoreError = app.saveShortcut(command.defaultShortcut, for: command)
				}
			}
		}
		if let problem = app.shortcutProblems[command] {
			Text(problem).font(.callout)
			Button("Retry Shortcut") { app.retryShortcut(for: command) }
		}
	}
}
