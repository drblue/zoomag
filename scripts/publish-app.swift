import Foundation

// Both directories live on the build volume. Replace the whole bundle so
// removed resources cannot survive a rebuild and invalidate its signature.
let files = FileManager.default
let source = URL(fileURLWithPath: CommandLine.arguments[1])
let destination = URL(fileURLWithPath: CommandLine.arguments[2])
if files.fileExists(atPath: destination.path) {
	_ = try files.replaceItemAt(destination, withItemAt: source, options: .usingNewMetadataOnly)
} else {
	try files.moveItem(at: source, to: destination)
}
