// swift-tools-version:5.9
import PackageDescription

let package = Package(
	name: "OTPFields",
	platforms: [
		.iOS(.v15),
		.macOS(.v13),
		.tvOS(.v15),
		.watchOS(.v9)
	],
	products: [
		.library(
			name: "OTPFields",
			targets: ["OTPFields"]
		)
	],
	targets: [
		.target(
			name: "OTPFields",
			path: "Sources/OTPFields"
		),
		.testTarget(
			name: "OTPFieldsTests",
			dependencies: ["OTPFields"],
			path: "Tests/OTPFieldsTests"
		)
	]
)
