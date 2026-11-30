// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "HuddleEye",
  platforms: [.macOS(.v13)],
  targets: [
    .target(name: "HuddleEyeCore"),
    .executableTarget(name: "HuddleEye", dependencies: ["HuddleEyeCore"]),
    .testTarget(name: "HuddleEyeCoreTests", dependencies: ["HuddleEyeCore"]),
  ]
)
