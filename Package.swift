// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "mail",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Mail", targets: ["Mail"]),
        .library(name: "Mail Outbox", targets: ["Mail Outbox"]),
    ],
    traits: [
        .trait(name: "FileSystem", description: "Mail Outbox: the sender that writes .eml files, over file-system")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/email", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5322", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
    ],
    targets: [
        .target(
            name: "Mail",
            dependencies: [
                .product(name: "Email", package: "email"),
                .product(name: "Interface", package: "interface"),
            ]
        ),
        .target(
            name: "Mail Outbox",
            dependencies: [
                .target(name: "Mail"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
                .product(name: "File System", package: "file-system"),
            ]
        ),
        .testTarget(
            name: "Mail Tests",
            dependencies: [
                .target(name: "Mail"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
            ]
        ),
        .testTarget(
            name: "Mail Outbox Tests",
            dependencies: [
                .target(name: "Mail Outbox"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
                .product(name: "File System", package: "file-system"),
                .product(name: "File System Test Support", package: "file-system"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
