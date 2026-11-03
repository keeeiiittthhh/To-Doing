// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ToDoing",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ToDoingCore"),
        .executableTarget(name: "ToDoing", dependencies: ["ToDoingCore"]),
        .testTarget(name: "ToDoingCoreTests", dependencies: ["ToDoingCore"]),
        .testTarget(name: "ToDoingTests", dependencies: ["ToDoing"]),
    ]
)
