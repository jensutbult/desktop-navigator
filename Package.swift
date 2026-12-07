// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DesktopNavigator",
    platforms: [.macOS("27.0")],
    targets: [
        .executableTarget(
            name: "DesktopNavigator",
            path: "Sources/DesktopNavigator"
        )
    ]
)
