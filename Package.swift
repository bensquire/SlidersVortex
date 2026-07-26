// swift-tools-version:5.9
import PackageDescription

// SwiftPM is here for `swift build` type-checking, `swift test`, and
// `swift format`. It cannot emit a loadable .saver bundle (that needs
// `swiftc -emit-library -Xlinker -bundle`), so build.sh remains the one
// place the shipping bundle is produced.
let package = Package(
    name: "SlidersVortex",
    platforms: [.macOS(.v11)],
    targets: [
        .target(name: "VortexSaver", path: "Sources"),
        .testTarget(name: "VortexTests", path: "Tests/VortexTests"),
    ]
)
