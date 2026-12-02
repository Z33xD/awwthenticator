// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "OpenSSLProbe",
    targets: [
        .systemLibrary(name: "COpenSSL"),
        .executableTarget(name: "OpenSSLProbe", dependencies: ["COpenSSL"], linkerSettings: [
            .linkedLibrary("libcrypto", .when(platforms: [.windows])),
            .linkedLibrary("crypto", .when(platforms: [.macOS])),
        ]),
    ]
)
