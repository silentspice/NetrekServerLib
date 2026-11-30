// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "NetrekServerLib",
    platforms: [
        .macOS(.v12),
        .iOS(.v15),
        .tvOS(.v15),
    ],
    products: [
        // The engine core: the classic server's rules, with no networking.
        // The training missions build on it from the private
        // ParallaxMissions package (SSS-389), through the GameDirector hook.
        .library(name: "NetrekServerLib", targets: ["NetrekServerLib"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-log.git", from: "1.0.0"),
        .package(url: "https://github.com/apple/swift-crypto", from: "1.0.0"),
        // The library uses only its NetrekWire product (the packet structs).
        // The tests also use NetrekProtocol, to check that what the server
        // sends parses in the client.
        // 0.4.x only (SSS-401): NetrekProtocol is 0.x, so a new minor may change its API. The app and
        // ParallaxMissions take the same URL and range, so SwiftPM sees one package.
        .package(url: "https://github.com/silentspice/NetrekProtocol.git", .upToNextMinor(from: "0.4.0")),
    ],
    targets: [
        .target(name: "NetrekServerLib", dependencies: [
            .product(name: "Logging", package: "swift-log"),
            .product(name: "Crypto", package: "swift-crypto"),
            .product(name: "NetrekWire", package: "NetrekProtocol"),
        ]),
        .testTarget(name: "NetrekServerLibTests", dependencies: [
            "NetrekServerLib",
            .product(name: "NetrekWire", package: "NetrekProtocol"),
            .product(name: "NetrekProtocol", package: "NetrekProtocol"),
        ]),
    ]
)
