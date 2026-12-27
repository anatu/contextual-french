// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "pitch",
  platforms: [.macOS(.v15)],
  targets: [.executableTarget(name: "pitch", swiftSettings: [.swiftLanguageMode(.v5)])]
)
