// swift-tools-version: 5.9
//
// RestzeitCore – plattformunabhängige Kernlogik der App „Restzeit“.
//
// Enthält ausschließlich Foundation-Code (keine UI, kein SwiftData), damit
// App, Widgets und Tests dieselben Berechnungen verwenden. Das Paket lässt
// sich mit `swift test` auch ohne Xcode (z. B. unter Linux) testen.

import PackageDescription

let package = Package(
    name: "RestzeitCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "RestzeitCore", targets: ["RestzeitCore"])
    ],
    targets: [
        .target(name: "RestzeitCore"),
        .testTarget(name: "RestzeitCoreTests", dependencies: ["RestzeitCore"])
    ]
)
