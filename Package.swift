// swift-tools-version: 5.10
import PackageDescription

let package = Package(
	name: "Zoomag",
	platforms: [.macOS(.v14)],
	targets: [
		.target(name: "LoupeCore"),
		.executableTarget(name: "Zoomag", dependencies: ["LoupeCore"]),
		.testTarget(name: "LoupeCoreTests", dependencies: ["LoupeCore"]),
		.testTarget(name: "ZoomagTests", dependencies: ["Zoomag", "LoupeCore"])
	]
)
