#if Interface && JSON && Form
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Interface
    import Parser
    import Serializer

    enum Maze {

        enum Sign: String, Hashable, Sendable {
            case open
            case refused
            case malformed
        }

        struct Door: Coding, Sendable {
            typealias Input = HTTP.Router.Request
            typealias Output = Void
            typealias Buffer = HTTP.Router.Request
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            let name: String

            var field: HTTP.Field.Name { .init(unchecked: "x-\(name)") }

            var refusal: HTTP.Router.Error { .refused(.init(.header(name), expected: "an open door")) }

            func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
                switch input.headers[field].first.flatMap({ Sign(rawValue: $0.text) }) {
                case .open: return
                case .refused: throw refusal
                case .malformed: throw .malformed
                case nil: throw .mismatch
                }
            }

            func serialize(_ output: Void, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
                buffer.headers.append(HTTP.Field(name: field, value: .init(unchecked: Sign.open.rawValue)))
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Left: Left.Interface, Sendable {
            protocol Interface {
                func turn() async throws(Shop.Failure) -> Shop.Receipt
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Right: Right.Interface, Sendable {
            protocol Interface {
                func turn() async throws(Shop.Failure) -> Shop.Receipt
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                var left: Maze.Left { get }
                var right: Maze.Right { get }
                func enter() async throws(Shop.Failure) -> Shop.Receipt
                func leave() async throws(Shop.Failure) -> Shop.Receipt
            }
        }
    }

    extension Maze.Left.Turn: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            Maze.Door(name: "left")
        }
    }

    extension Maze.Right.Turn: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            Maze.Door(name: "right")
        }
    }

    extension Maze.API.Enter: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            Maze.Door(name: "enter")
        }
    }

    extension Maze.API.Leave: HTTP.Operation {
        static var isAddressed: Bool { true }

        static var route: HTTP.Route<Input> {
            .post
            Maze.Door(name: "leave")
        }
    }

    extension Maze.Left: HTTP.Interface {}

    extension Maze.Right: HTTP.Interface {}

    extension Maze.API: HTTP.Interface {}

    extension Maze {

        static let api = API(
            enter: { _ in .init(number: "enter") },
            leave: { _ in .init(number: "leave") },
            left: Left(turn: { _ in .init(number: "left") }),
            right: Right(turn: { _ in .init(number: "right") })
        )

        static func request(_ signs: [String: Sign]) -> HTTP.Router.Request {
            HTTP.Router.Request(
                method: .post,
                target: .init(unchecked: "/"),
                headers: .init(signs.map { HTTP.Field(name: Door(name: $0.key).field, value: .init(unchecked: $0.value.rawValue)) })
            )
        }
    }
#endif
