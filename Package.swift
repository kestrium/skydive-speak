// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SkydiveSpeak",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SayCore"),
        .executableTarget(name: "SkydiveSpeak", dependencies: ["SayCore"]),
        .executableTarget(name: "SayCoreCheck", dependencies: ["SayCore"]),
    ]
)
