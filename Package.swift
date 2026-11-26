// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Stickers",
    platforms: [.macOS(.v13)],
    targets: [.executableTarget(name: "Stickers", exclude: ["Info.plist"])],
    swiftLanguageModes: [.v5]
)
