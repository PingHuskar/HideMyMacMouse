// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HideMyMacMouse",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "HideMyMacMouse",
            path: "Sources/HideMyMacMouse",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
