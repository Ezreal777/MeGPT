// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "MeGPT", platforms: [.macOS(.v14)], targets: [
    .executableTarget(name: "MeGPT", path: "Sources", linkerSettings: [
        .linkedFramework("Carbon"), .linkedLibrary("sqlite3")
    ])
])
