import LoupeCore
import SwiftUI

struct ShortcutEditor: View {
	@ObservedObject var app: AppDelegate
	@State private var key: String
	@State private var modifiers: LoupeShortcut.Modifiers
	@State private var error: String?
	@Environment(\.dismiss) private var dismiss

	init(app: AppDelegate, value: LoupeShortcut) {
		self.app = app
		_key = State(initialValue: value.key)
		_modifiers = State(initialValue: value.modifiers)
	}

	var body: some View {
		let value = LoupeShortcut(key: key, modifiers: modifiers)
		VStack(alignment: .leading, spacing: 12) {
			Text("Show or hide loupe").font(.headline)
			HStack {
				modifierButton("⌃", "Control", .control)
				modifierButton("⌥", "Option", .option)
				modifierButton("⇧", "Shift", .shift)
				modifierButton("⌘", "Command", .command)
				Picker("Key", selection: $key) {
					ForEach(app.keyboard.keys, id: \.self) { key in
						Text(LoupeShortcut.keyLabel(key)).tag(key)
					}
				}
				.labelsHidden()
				.fixedSize()
			}
			if !value.isValid {
				Text("Include Control, Option or Command, or choose a function key.")
					.font(.callout)
			} else if let error {
				Text(error).font(.callout)
			}
			HStack {
				Button("Default") {
					key = LoupeShortcut.standard.key
					modifiers = LoupeShortcut.standard.modifiers
				}
				Spacer()
				Button("Cancel") { dismiss() }
				Button("Save") {
					error = app.saveShortcut(value)
					if error == nil { dismiss() }
				}
				.disabled(!value.isValid || app.keyboard.codes[key] == nil)
				.keyboardShortcut(.defaultAction)
			}
		}
		.padding(16)
		.frame(width: 300)
		.onChange(of: value) { _, _ in error = nil }
	}

	private func modifierButton(_ symbol: String, _ name: String, _ flag: LoupeShortcut.Modifiers) -> some View {
		Toggle(symbol, isOn: Binding(
			get: { modifiers.contains(flag) },
			set: { if $0 { modifiers.insert(flag) } else { modifiers.remove(flag) } }
		))
		.toggleStyle(.button)
		.help(name)
		.accessibilityLabel(name)
	}
}
