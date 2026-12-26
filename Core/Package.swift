// swift-tools-version: 5.9
// The rules of AMS CountDown: what a countdown is, how its days, work days and milestones are counted,
// which notices wait, and how two copies of the file become one. No screen and no disk here.
// 🚨 Nothing real ever lives in this repository: every example, test and picture uses invented countdowns.
import PackageDescription

let package = Package(
    name: "CountDownCore",
    defaultLocalization: "en",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "CountDownCore", targets: ["CountDownCore"])],
    targets: [
        .target(name: "CountDownCore"),
        .testTarget(name: "CountDownCoreTests", dependencies: ["CountDownCore"]),
    ]
)
