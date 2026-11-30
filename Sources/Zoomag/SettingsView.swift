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
				LabeledContent("Show or hide loupe") {
					Button(recorder.prompt ?? app.activeShortcut?.label ?? "Set Shortcut…") {
						restoreError = nil
						app.recordShortcut()
					}
						.accessibilityLabel("Change show or hide loupe shortcut")
						.help("Click and press a shortcut. Press Escape to cancel.")
						.contextMenu {
							Button("Restore Default (⌥Z)") {
								recorder.cancel()
								restoreError = app.saveShortcut(.standard)
							}
						}
				}
				if let error = recorder.error ?? restoreError {
					Text(error).font(.callout)
				} else if recorder.isRecording {
					Text("Press Escape to cancel.").font(.callout)
				}
				if let problem = app.shortcutProblem {
					Text(problem)
					Button("Retry Shortcut") { app.registerShortcut() }
				}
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
}
