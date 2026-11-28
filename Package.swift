// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "XcodeConfigProvider",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        .library(name: "XcodeConfigProvider", targets: ["XcodeConfigProvider"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.2.1"),
        // Local until PropertyListConfiguration is published; then a URL dependency.
        .package(path: "../PropertyListConfiguration"),
    ],
    targets: [
        .target(
            name: "XcodeConfigProvider",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "PropertyListConfiguration", package: "PropertyListConfiguration"),
            ]
        ),
        .testTarget(
            name: "XcodeConfigProviderTests",
            dependencies: [
                "XcodeConfigProvider",
                .product(name: "ConfigurationTesting", package: "swift-configuration"),
            ],
            resources: [.copy("Fixtures/BundleFixture.bundle")]
        ),
    ]
)
