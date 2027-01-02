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
        .library(name: "Mail SMTP", targets: ["Mail SMTP"]),
        .library(name: "Mail Test Support", targets: ["Mail Test Support"]),
    ],
    traits: [
        .trait(name: "FileSystem", description: "Mail Outbox: the sender that writes .eml files, over file-system"),
        .trait(name: "SMTP", description: "Mail SMTP: the sender that hands letters to a mail server, over smtp"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/email", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5322", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2045", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5321", branch: "main"),
        .package(url: "https://github.com/rule-codes/smtp", branch: "main"),
        .package(url: "https://github.com/rule-codes/stream", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Mail",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "Email", package: "email"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
                .product(name: "Interface", package: "interface"),
            ]
        ),
        .target(
            name: "Mail Outbox",
            dependencies: [
                .target(name: "Mail"),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["FileSystem"])),
            ]
        ),
        .target(
            name: "Mail SMTP",
            dependencies: [
                .target(name: "Mail"),
                .product(name: "IETF RFC 5321", package: "ietf-rfc-5321", condition: .when(traits: ["SMTP"])),
                .product(name: "SMTP", package: "smtp", condition: .when(traits: ["SMTP"])),
                .product(name: "Stream", package: "stream", condition: .when(traits: ["SMTP"])),
            ]
        ),
        .target(
            name: "Mail Test Support",
            dependencies: [
                .target(name: "Mail"),
                .product(name: "Email", package: "email"),
            ]
        ),
        .testTarget(
            name: "Mail Tests",
            dependencies: [
                .target(name: "Mail"),
                .target(name: "Mail Test Support"),
                .product(name: "Email", package: "email"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
            ]
        ),
        .testTarget(
            name: "Mail SMTP Tests",
            dependencies: [
                .target(name: "Mail SMTP"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045", condition: .when(traits: ["SMTP"])),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322", condition: .when(traits: ["SMTP"])),
                .product(name: "SMTP", package: "smtp", condition: .when(traits: ["SMTP"])),
                .product(name: "SMTP Test Support", package: "smtp", condition: .when(traits: ["SMTP"])),
                .product(name: "Stream", package: "stream", condition: .when(traits: ["SMTP"])),
                .product(name: "Stream Test Support", package: "stream", condition: .when(traits: ["SMTP"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["SMTP"])),
            ]
        ),
        .testTarget(
            name: "Mail Outbox Tests",
            dependencies: [
                .target(name: "Mail Outbox"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322", condition: .when(traits: ["FileSystem"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["FileSystem"])),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["FileSystem"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["FileSystem"])),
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
