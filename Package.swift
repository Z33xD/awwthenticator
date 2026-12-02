// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Awwthenticator",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AuthCore", targets: [.target(name: "AuthCore")]),
        .library(name: "COpenSSL", targets: [.systemLibrary(name: "COpenSSL")]),
    ],
    targets: [
        .systemLibrary(name: "COpenSSL", path: "Sources/COpenSSL"),
        .target(name: "AuthCore", dependencies: [.COpenSSL], linkerSettings: [
            .linkedLibrary("libcrypto", .when(platforms: [.windows])),
            .linkedLibrary("crypto", .when(platforms: [.macOS])),
        ]),
        .executableTarget(name: "Awwthenticator", dependencies: ["AuthCore"]),
        .testTarget(name: "AuthCoreTests", dependencies: ["AuthCore"]),
    ]
)
