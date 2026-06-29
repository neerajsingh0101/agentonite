// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "agentonite",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.7.0")
    ],
    targets: [
        .executableTarget(
            name: "agentonite",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            resources: [
                .copy("Resources/AppIcon.icns"),
                .copy("Resources/hooks")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
