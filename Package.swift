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
            name: "HTTP Router Test Support",
            targets: ["HTTP Router Test Support"]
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
            name: "HTTP Router XML",
            targets: ["HTTP Router XML"]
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
            name: "HTTP Router Arguments",
            targets: ["HTTP Router Arguments"]
        ),
        .library(
            name: "HTTP Router Interface",
            targets: ["HTTP Router Interface"]
        ),
        .library(
            name: "HTTP Router Stream",
            targets: ["HTTP Router Stream"]
        ),
        .library(
            name: "HTTP Router Sitemap",
            targets: ["HTTP Router Sitemap"]
        ),
        .library(
            name: "HTTP Router Sealed",
            targets: ["HTTP Router Sealed"]
        ),
        .library(
            name: "HTTP Router Dependency",
            targets: ["HTTP Router Dependency"]
        ),
    ],
    traits: [
        .trait(name: "JSON", description: "HTTP Router JSON: JSON bodies through a JSON coder of json, without Foundation"),
        .trait(name: "XML", description: "HTTP Router XML: XML bodies through an XML coder of xml"),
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
        .trait(
            name: "Stream",
            description: "HTTP Router Stream: with Interface and JSON, a reply read part by part, from server-sent events, lines of JSON or raw bytes"
        ),
        .trait(
            name: "AmazonEventStream",
            description: "HTTP Router Stream: with Stream, Interface and JSON, also from the messages of amazon-event-stream, with parts in JSON, or in XML with the trait XML"
        ),
        .trait(
            name: "Arguments",
            description: "HTTP Router Arguments: with Form and JSON, the headers, the upload and the reply of a call as JSON, for a tool or a command line"
        ),
        .trait(name: "Sitemap", description: "HTTP Router Sitemap: a router's routes as a sitemap of sitemap"),
        .trait(
            name: "Sealed",
            description: "HTTP Router Sealed: a body, and a named cookie, sealed with ChaCha20-Poly1305 of ietf-rfc-8439, as base64url text",
            enabledTraits: ["Cookie"]
        ),
        .trait(name: "Dependency", description: "HTTP Router Dependency: a site's router as a dependency, `@Dependency(Site.self)`"),
        .trait(name: "Bearer", description: "HTTP.Bearer: a request's bearer token of ietf-rfc-6750, and with Interface, an answer that admits a request by it"),
        .trait(name: "Time", description: "HTTP.Query.moment: a query field of a moment in seconds since 1970, as an instant of time"),
        .trait(name: "Cookie", description: "HTTP.Cookie: a named cookie of a request and a set cookie of a response, through ietf-rfc-10025"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/amazon-event-stream", branch: "main"),
        .package(url: "https://github.com/rule-codes/async-sequence", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(url: "https://github.com/rule-codes/checkpoint", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/coder", branch: "main", traits: ["Checkpoint", "Optic", "Skip", "Byte", "Operation", "Map", "Pair", "Macros"]),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/map", branch: "main"),
        .package(url: "https://github.com/rule-codes/operation", branch: "main"),
        .package(url: "https://github.com/rule-codes/optic", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/parser", branch: "main"),
        .package(url: "https://github.com/rule-codes/pool", branch: "main", traits: ["Unbounded"]),
        .package(url: "https://github.com/rule-codes/serializer", branch: "main"),
        .package(url: "https://github.com/rule-codes/secret", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-1123", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-10025", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8439", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6750", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
        .package(url: "https://github.com/rule-codes/iana-media-types", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2045", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2046", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2183", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-7578", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/json",
            branch: "main",
            traits: [
                "Macros",
                .trait(name: "Foundation", condition: .when(traits: ["Foundation"])),
                .trait(name: "Operation", condition: .when(traits: ["Arguments"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/form",
            branch: "main",
            traits: ["Macros", .trait(name: "JSON", condition: .when(traits: ["Arguments", "JSON"]))]
        ),
        .package(url: "https://github.com/rule-codes/stream", branch: "main"),
        .package(url: "https://github.com/rule-codes/whatwg-html", branch: "main"),
        .package(url: "https://github.com/rule-codes/xml", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/sitemap",
            branch: "main",
            traits: [.defaults, .trait(name: "BCP47", condition: .when(traits: ["Sitemap"]))]
        ),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "HTTP Router",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Map", package: "map"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Pool Unbounded", package: "pool"),
                .product(name: "IETF RFC 1123", package: "ietf-rfc-1123"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 10025", package: "ietf-rfc-10025"),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["Bearer"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "IANA Media Types", package: "iana-media-types"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "HTTP Router Form",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Interface", condition: .when(traits: ["Interface"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["JSON"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Form"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Form"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Form"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Form"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Form"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Form"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Form"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Form"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["Form"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["Form"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["Form"])),
            ]
        ),
        .target(
            name: "HTTP Router Multipart",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Multipart"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Multipart"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Multipart"])),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045", condition: .when(traits: ["Multipart"])),
                .product(name: "IETF RFC 2046", package: "ietf-rfc-2046", condition: .when(traits: ["Multipart"])),
                .product(name: "IETF RFC 2183", package: "ietf-rfc-2183", condition: .when(traits: ["Multipart"])),
                .product(name: "IETF RFC 7578", package: "ietf-rfc-7578", condition: .when(traits: ["Multipart"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Multipart"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["Multipart"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Multipart"])),
            ]
        ),
        .target(
            name: "HTTP Router Arguments",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Reply"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Arguments"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Arguments"])),
                .product(name: "Form JSON", package: "form", condition: .when(traits: ["Arguments"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Arguments"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Arguments"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Arguments"])),
                .product(name: "JSON Operation", package: "json", condition: .when(traits: ["Arguments"])),
            ]
        ),
        .target(
            name: "HTTP Router Interface",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Reply"),
                .product(name: "Async Sequence", package: "async-sequence", condition: .when(traits: ["Interface"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Interface"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Interface"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Interface"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["Interface"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Interface"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["Bearer"])),
                .product(name: "Secret", package: "secret", condition: .when(traits: ["Bearer"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Interface"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Interface"])),
                .product(name: "Optic", package: "optic", condition: .when(traits: ["Interface"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["Interface"])),
                .product(name: "Pool Unbounded", package: "pool", condition: .when(traits: ["Interface"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["Interface"])),
            ]
        ),
        .target(
            name: "HTTP Router JSON",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Interface", condition: .when(traits: ["Interface"])),
                .target(name: "HTTP Router Reply", condition: .when(traits: ["Interface"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["JSON"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["JSON"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["JSON"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["JSON"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["JSON"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["JSON"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["JSON"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["JSON"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["JSON"])),
            ]
        ),
        .target(
            name: "HTTP Router Stream",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Interface"),
                .target(name: "HTTP Router Reply"),
                .product(name: "Async Sequence", package: "async-sequence", condition: .when(traits: ["Stream"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["Stream"])),
                .product(name: "Amazon Event Stream", package: "amazon-event-stream", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Stream"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Stream"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Stream"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Stream"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Stream"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Stream"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["Stream"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["Stream"])),
                .product(name: "Stream", package: "stream", condition: .when(traits: ["Stream"])),
                .product(name: "WHATWG HTML", package: "whatwg-html", condition: .when(traits: ["Stream"])),
                .product(name: "WHATWG HTML Server Sent Events", package: "whatwg-html", condition: .when(traits: ["Stream"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["XML"])),
            ]
        ),
        .target(
            name: "HTTP Router XML",
            dependencies: [
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Reply", condition: .when(traits: ["Either"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["XML"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["XML"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["XML"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["XML"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["XML"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["XML"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["XML"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["XML"])),
            ]
        ),
        .target(
            name: "HTTP Router Foundation Integration",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Foundation"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Foundation"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Foundation"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["Foundation"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Foundation"])),
                .product(name: "JSON Foundation Integration", package: "json", condition: .when(traits: ["Foundation"])),
            ]
        ),
        .target(
            name: "HTTP Router Sitemap",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Sitemap"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Sitemap"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Sitemap"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Sitemap"])),
                .product(name: "Sitemap", package: "sitemap", condition: .when(traits: ["Sitemap"])),
                .product(name: "Sitemap Language Alternates", package: "sitemap", condition: .when(traits: ["Sitemap"])),
            ]
        ),
        .target(
            name: "HTTP Router Sealed",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Sealed"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Sealed"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Sealed"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["Sealed"])),
                .product(name: "IETF RFC 10025", package: "ietf-rfc-10025", condition: .when(traits: ["Sealed"])),
                .product(name: "IETF RFC 8439", package: "ietf-rfc-8439", condition: .when(traits: ["Sealed"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Sealed"])),
                .product(name: "Random", package: "random", condition: .when(traits: ["Sealed"])),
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
        .target(
            name: "HTTP Router Dependency",
            dependencies: [
                .target(name: "HTTP Router"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Dependency"])),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Dependency"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Dependency"])),
            ]
        ),
        .target(
            name: "HTTP Router Test Support",
            dependencies: [
                .target(name: "HTTP Router Reply"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router Interface"),
                .target(name: "HTTP Router JSON"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Stream"),
                .product(name: "Byte Test Support", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "HTTP", package: "http"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Async Sequence", package: "async-sequence", condition: .when(traits: ["Interface"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
                .product(name: "Operation Test Support", package: "operation", condition: .when(traits: ["Interface"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Form"])),
            ]
        ),
        .testTarget(
            name: "HTTP Router Arguments Tests",
            dependencies: [
                .target(name: "HTTP Router Arguments"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Reply"),
                .product(name: "Byte", package: "byte"),
                .product(
                    name: "Form",
                    package: "form",
                    condition: .when(traits: ["Arguments", "Form", "JSON", "Multipart"])
                ),
                .product(
                    name: "Form Macros",
                    package: "form",
                    condition: .when(traits: ["Arguments", "Form", "JSON", "Multipart"])
                ),
                .product(name: "HTTP", package: "http"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(
                    name: "JSON",
                    package: "json",
                    condition: .when(traits: ["Arguments", "Form", "JSON", "Multipart"])
                ),
            ]
        ),
        .testTarget(
            name: "HTTP Router Dependency Tests",
            dependencies: [
                .target(name: "HTTP Router Dependency"),
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Interface"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "Dependency Test Support", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "HTTP", package: "http"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Optic", package: "optic"),
                .product(name: "Optic Prism Macro", package: "optic"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Tests",
            dependencies: [
                .target(name: "HTTP Router Test Support"),
                .product(name: "Parser", package: "parser"),
                .target(name: "HTTP Router"),
                .target(name: "HTTP Router Foundation Integration", condition: .when(traits: ["Foundation"])),
                .target(name: "HTTP Router JSON", condition: .when(traits: ["JSON"])),
                .target(name: "HTTP Router Interface"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["JSON"])),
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
                .product(name: "IETF RFC 10025", package: "ietf-rfc-10025"),
                .product(
                    name: "IETF RFC 6750",
                    package: "ietf-rfc-6750",
                    condition: .when(traits: ["Bearer"])
                ),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "IANA Media Types", package: "iana-media-types"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .testTarget(
            name: "HTTP Router Interface Tests",
            dependencies: [
                .target(name: "HTTP Router Test Support"),
                .target(name: "HTTP Router Interface"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router JSON"),
                .target(name: "HTTP Router XML"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Reply"),
                .target(name: "HTTP Router"),
                .product(name: "Async Sequence", package: "async-sequence", condition: .when(traits: ["Interface"])),
                .product(name: "HTTP", package: "http"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Coder Macros", package: "coder"),
                .product(name: "Either", package: "either"),
                .product(
                    name: "Form",
                    package: "form",
                    condition: .when(traits: ["Form", "Interface", "JSON", "Multipart"])
                ),
                .product(
                    name: "Form JSON",
                    package: "form",
                    condition: .when(traits: ["Form", "Interface", "JSON"])
                ),
                .product(
                    name: "Form Macros",
                    package: "form",
                    condition: .when(traits: ["Form", "Interface", "JSON", "Multipart"])
                ),
                .product(name: "Interface", package: "interface"),
                .product(name: "Interface Test Support", package: "interface"),
                .product(
                    name: "Secret",
                    package: "secret",
                    condition: .when(traits: ["Bearer", "Form", "Interface", "JSON"])
                ),
                .product(name: "IANA Media Types", package: "iana-media-types"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(
                    name: "IETF RFC 6750",
                    package: "ietf-rfc-6750",
                    condition: .when(traits: ["Bearer", "Form", "Interface", "JSON"])
                ),
                .product(
                    name: "IETF RFC 7578",
                    package: "ietf-rfc-7578",
                    condition: .when(traits: ["Multipart"])
                ),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(
                    name: "JSON",
                    package: "json",
                    condition: .when(traits: ["Form", "Interface", "JSON"])
                ),
                .product(
                    name: "Compiler Test Support",
                    package: "compiler",
                    condition: .when(traits: ["Interface"])
                ),
                .product(
                    name: "JSON Macros",
                    package: "json",
                    condition: .when(traits: ["Form", "Interface", "JSON"])
                ),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Interface"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["XML"])),
                .product(name: "Parser", package: "parser"),
                .product(name: "Serializer", package: "serializer"),
                .product(
                    name: "Standard Library Extensions Test Support",
                    package: "standard-library-extensions",
                    condition: .when(traits: ["Interface", "JSON"])
                ),
            ],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "HTTP Router Stream Tests",
            dependencies: [
                .target(name: "HTTP Router Test Support"),
                .target(name: "HTTP Router Stream"),
                .target(name: "HTTP Router Form"),
                .target(name: "HTTP Router Interface"),
                .target(name: "HTTP Router JSON"),
                .target(name: "HTTP Router Multipart"),
                .target(name: "HTTP Router Reply"),
                .target(name: "HTTP Router"),
                .product(name: "Async Sequence", package: "async-sequence", condition: .when(traits: ["Stream"])),
                .product(name: "Amazon Event Stream", package: "amazon-event-stream", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Stream"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Stream"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Stream"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["Stream"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Stream"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Stream"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Stream"])),
                .product(name: "IANA Media Types", package: "iana-media-types", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Stream"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Stream"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["AmazonEventStream"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Stream"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Stream"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Stream"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["XML"])),
                .product(
                    name: "Standard Library Extensions Test Support",
                    package: "standard-library-extensions",
                    condition: .when(traits: ["Form", "Interface", "JSON", "Multipart", "Stream"])
                ),
            ]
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
                .product(name: "Sitemap Language Alternates", package: "sitemap", condition: .when(traits: ["Sitemap"])),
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
                .product(name: "IETF RFC 10025", package: "ietf-rfc-10025"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "IANA Media Types", package: "iana-media-types"),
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
                .product(name: "IETF RFC 10025", package: "ietf-rfc-10025"),
                .product(name: "IETF RFC 8439", package: "ietf-rfc-8439", condition: .when(traits: ["Sealed"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "IANA Media Types", package: "iana-media-types"),
                .product(name: "Random", package: "random", condition: .when(traits: ["Sealed"])),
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
