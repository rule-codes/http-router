// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "http-router",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "HTTP Router",
            targets: ["HTTP Router"]
        ),
        .library(
            name: "HTTP Router Reply",
            targets: ["HTTP Router Reply"]
        ),
        .library(
            name: "HTTP Router JSON",
            targets: ["HTTP Router JSON"]
        ),
        .library(
            name: "HTTP Router Foundation Integration",
            targets: ["HTTP Router Foundation Integration"]
        ),
        .library(
            name: "HTTP Router Form",
            targets: ["HTTP Router Form"]
        ),
        .library(
            name: "HTTP Router Multipart",
            targets: ["HTTP Router Multipart"]
        ),
        .library(
            name: "HTTP Router Interface",
            targets: ["HTTP Router Interface"]
        ),
        .library(
            name: "HTTP Router Sitemap",
            targets: ["HTTP Router Sitemap"]
        ),
        .library(
            name: "HTTP Router Sealed",
            targets: ["HTTP Router Sealed"]
        ),
    ],
    traits: [
        .trait(name: "JSON", description: "HTTP Router JSON: JSON bodies through a JSON coder of json, without Foundation"),
        .trait(
            name: "Foundation",
            description: "HTTP Router Foundation Integration: Codable JSON bodies through json's Foundation integration"
        ),
        .trait(name: "Either", description: "HTTP Router Reply: a router's responses as replies, each an Either of a refusal and a success"),
        .trait(name: "Form", description: "HTTP Router Form: a form body, a form query and a path segment through a form coder of form"),
        .trait(name: "Multipart", description: "HTTP Router Multipart: a multipart/form-data body through ietf-rfc-7578, and with Form, through a form coder of form"),
        .trait(
            name: "Interface",
            description: "HTTP Router Interface: an interface's router, client and answer from its operations' typed routes",
            enabledTraits: ["Either"]
        ),
        .trait(name: "Sitemap", description: "HTTP Router Sitemap: a router's routes as a sitemap of sitemap"),
        .trait(name: "Sealed", description: "HTTP Router Sealed: a body, and a named cookie, sealed with ChaCha20-Poly1305 of ietf-rfc-8439, as base64url text"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(url: "https://github.com/rule-codes/checkpoint", branch: "main"),
        .package(url: "https://github.com/rule-codes/coder", branch: "main", traits: ["Checkpoint", "Optic", "Skip", "Byte", "Operation", "Map", "Pair"]),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/map", branch: "main"),
        .package(url: "https://github.com/rule-codes/operation", branch: "main"),
        .package(url: "https://github.com/rule-codes/optic", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/parser", branch: "main"),
        .package(url: "https://github.com/rule-codes/serializer", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6265", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8439", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6750", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2045", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2046", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-7578", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main", traits: ["Macros"]),
        .package(url: "https://github.com/rule-codes/form", branch: "main", traits: ["Macros"]),
        .package(
            url: "https://github.com/rule-codes/sitemap",
            branch: "main",
            traits: [.defaults, .trait(name: "BCP47", condition: .when(traits: ["Sitemap"]))]
        ),
    ],
    targets: [
        .target(
            name: "HTTP Router",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Coder", package: "coder"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Map", package: "map"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Parser", package: "parser"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265"),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Serializer", package: "serializer"),
            ]
        ),
        .target(
            name: "HTTP Router Form",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Form", package: "form"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
            ]
        ),
        .target(
            name: "HTTP Router Multipart",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045"),
                .product(name: "IETF RFC 2046", package: "ietf-rfc-2046"),
                .product(name: "IETF RFC 7578", package: "ietf-rfc-7578"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Form", package: "form"),
            ]
        ),
        .target(
            name: "HTTP Router Interface",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Reply"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(name: "Interface", package: "interface"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
            ]
        ),
        .target(
            name: "HTTP Router JSON",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Interface", condition: .when(traits: ["Interface"])),
                .target(name: "HTTP Router Reply", condition: .when(traits: ["Interface"])),
                .product(name: "Operation", package: "operation"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "JSON", package: "json"),
            ]
        ),
        .target(
            name: "HTTP Router Foundation Integration",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "JSON", package: "json"),
                .product(name: "JSON Foundation Integration", package: "json"),
            ]
        ),
        .target(
            name: "HTTP Router Sitemap",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Coder", package: "coder"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Sitemap", package: "sitemap"),
                .product(name: "Sitemap Language Alternates", package: "sitemap"),
            ]
        ),
        .target(
            name: "HTTP Router Sealed",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "HTTP", package: "http"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265"),
                .product(name: "IETF RFC 8439", package: "ietf-rfc-8439"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Random", package: "random"),
            ]
        ),
        .target(
            name: "HTTP Router Reply",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Parser", package: "parser"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Serializer", package: "serializer"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Tests",
            dependencies: [
                .product(name: "Parser", package: "parser"),
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Foundation Integration", condition: .when(traits: ["Foundation"])),
                .target(name: "HTTP Router JSON", condition: .when(traits: ["JSON"])),
                .target(name: "HTTP Router Interface"),
                .product(name: "JSON", package: "json"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Optic", package: "optic"),
                .product(name: "Optic Prism Macro", package: "optic"),
                .product(name: "Optic Case Macro", package: "optic"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265"),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Tagged", package: "tagged"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Interface Tests",
            dependencies: [
                .target(name: "HTTP Router Interface"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router JSON"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Reply"),
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(name: "Form", package: "form"),
                .product(name: "Form Macros", package: "form"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Interface Test Support", package: "interface"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 7578", package: "ietf-rfc-7578"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "JSON", package: "json"),
                .product(name: "Compiler Test Support", package: "compiler"),
                .product(name: "JSON Macros", package: "json"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
            ],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "HTTP Router Sitemap Tests",
            dependencies: [
                .target(name: "HTTP Router Sitemap", condition: .when(traits: ["Sitemap"])),
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Parser", package: "parser"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Sitemap", package: "sitemap"),
                .product(name: "Sitemap Language Alternates", package: "sitemap"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Reply Tests",
            dependencies: [
                .target(name: "HTTP Router Reply"),
                .target(name: "HTTP Router"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Parser", package: "parser"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Tagged", package: "tagged"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Sealed Tests",
            dependencies: [
                .target(name: "HTTP Router Sealed"),
                .target(name: "HTTP Router"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "HTTP", package: "http"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265"),
                .product(name: "IETF RFC 8439", package: "ietf-rfc-8439"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Random", package: "random"),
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
