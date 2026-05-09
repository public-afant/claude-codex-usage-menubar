// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClaudeCodexUsage",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "ClaudeCodexUsage",
            path: "Sources",
            linkerSettings: [
                .linkedFramework("WebKit"),
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Info.plist"
                ])
            ]
        )
    ]
)
