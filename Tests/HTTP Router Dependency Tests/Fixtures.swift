#if Dependency && Interface
    import Coder
    import Dependency
    import HTTP
    import HTTP_Router
    import HTTP_Router_Dependency
    import HTTP_Router_Interface
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import Operation
    import Optic
    import Optic_Prism_Macro
    import Parser
    import Serializer
    import Synchronization

    @Prisms
    enum Site: Equatable, Sendable {
        case home
        case article(Int)
    }

    extension Site: HTTP.Routable {
        static var router: some HTTP.Router.`Protocol`<Self> {
            Optic.Case.Coder(prisms.home) {
                .get
                HTTP.Segment.End()
            }
            Optic.Case.Coder(prisms.article) {
                .get
                "articles"
                HTTP.Segment.Value<Int>()
            }
        }
    }

    struct Menu {
        @Dependency(Site.self) var router

        func article(_ number: Int) throws -> String? {
            try router.target(for: .article(number)).reference
        }
    }

    enum Counted: HTTP.Routable {
        static let builds = Atomic<Int>(0)

        static var router: some HTTP.Router.`Protocol`<Int> {
            builds.add(1, ordering: .relaxed)
            return Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "counted"
                HTTP.Segment.Value<Int>()
            }
        }
    }

    enum Stray: HTTP.Routable, Sendable {
        case unprintable
        case server

        static var router: some HTTP.Router.`Protocol`<Self> { Printer() }

        struct Printer: Coding, Sendable {
            typealias Input = HTTP.Router.Request
            typealias Output = Stray
            typealias Buffer = HTTP.Router.Request
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Stray {
                throw .mismatch
            }

            func serialize(_ output: Stray, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
                switch output {
                case .unprintable: throw .unprintable
                case .server: buffer.target = .asterisk
                }
            }
        }
    }

    @Interface
    struct Greeter: Greeter.Interface, Sendable {
        protocol Interface {
            func greet() async -> String
        }
    }

    extension Greeter.Greet: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.origin(path: ["greeting"], query: nil)
        }
    }

    extension Greeter: HTTP.Routable {}

    extension Greeter: Dependency.Key {
        static let liveValue = Greeter(greet: { _ in "hello" })
    }

    @Interface
    struct Visitor: Visitor.Interface, Sendable {
        protocol Interface {
            func visit() async -> String
        }
    }

    extension Visitor.Visit: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.origin(path: ["visit"], query: nil)
        }
    }

    extension Visitor: HTTP.Routable {}

    extension Visitor: Dependency.Key.Test {
        static let testValue = Visitor(visit: { _ in "visited" })
    }
#endif
