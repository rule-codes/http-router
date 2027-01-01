#if Interface && JSON
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros
    import Standard_Library_Extensions_Test_Support
    import Testing

    enum Board {
        @Coded
        struct Note: Hashable, Sendable {
            var text: String
        }

        @Coded
        struct Refused: Swift.Error, Hashable, Sendable {
            var reason: String
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Notes: Notes.Interface, Sendable {
            protocol Interface {
                func pin(_ note: Board.Note) async throws(Board.Refused) -> Board.Note
                func clear() async throws(Board.Refused)
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "JSON::JSON.Coded"], inputAttributes: "@Coded")
        struct Pair: Pair.Interface, Sendable {
            protocol Interface {
                func join(left: String, right: Int) async throws(Board.Refused) -> Board.Note
                func count() async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "JSON::JSON.Coded"], inputAttributes: "@Coded")
        struct Keyed: Keyed.Interface, Sendable {
            protocol Interface {
                func pin(_ note: Board.Note) async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Bare: Bare.Interface, Sendable {
            protocol Interface {
                func pin(_ note: Board.Note) async throws(Board.Refused) -> Board.Note
            }
        }
    }

    extension Board.Refused: HTTP.Failure {

        static func unreachable(_ error: any Swift.Error) -> Self { .init(reason: "unreachable") }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .init(reason: "unreadable") }
    }

    extension Board.Notes: HTTP.Interface {
        static var segments: HTTP.Segments { .init("notes") }
    }

    extension Board.Notes.Pin: HTTP.Operation {}

    extension Board.Notes.Clear: HTTP.Acknowledged {}

    extension Board.Bare: HTTP.Interface {}

    extension Board.Pair: HTTP.Interface {}

    extension Board.Pair.Join: HTTP.Operation {}

    extension Board.Pair.Count: HTTP.Operation {}

    extension Board.Keyed: HTTP.Interface {}

    extension Board.Keyed.Pin: HTTP.Operation {}

    extension Board.Bare.Pin: HTTP.Operation {
        static var method: HTTP.Method { .put }
    }

    @Suite
    struct `Defaults Tests` {

        @Test
        func `an operation with no route is a POST to its interface path and name with its input as JSON`() throws {
            let input = Board.Notes.Pin.Input(Board.Note(text: "milk"))
            let request = try Board.Notes.Pin.route.request(for: input)

            #expect(request.method == .post)
            #expect(request.target.reference == "/notes/pin")
            #expect(request.content.map { String(decoding: $0.map(UInt8.init(bitPattern:)), as: UTF8.self) } == #"{"text":"milk"}"#)
            #expect(try Board.Notes.Pin.route.call(for: request) == input)
        }

        @Test
        func `an operation without input is a POST to its path with no body`() throws {
            let request = try Board.Notes.Clear.route.request(for: .init())

            #expect(request.method == .post)
            #expect(request.target.reference == "/notes/clear")
            #expect(try Board.Notes.Clear.route.call(for: request) == .init())
        }

        @Test
        func `an interface with no path routes by the operation name and the method can be overridden`() throws {
            let request = try Board.Bare.Pin.route.request(for: .init(Board.Note(text: "eggs")))

            #expect(request.method == .put)
            #expect(request.target.reference == "/pin")
        }

        @Test
        func `an input of several fields that is JSON coded is the JSON body`() throws {
            let input = Board.Pair.Join.Input(left: "a", right: 2)
            let request = try Board.Pair.Join.route.request(for: input)

            #expect(request.method == .post)
            #expect(request.target.reference == "/join")
            #expect(try Board.Pair.Join.route.call(for: request) == input)
        }

        @Test
        func `a single input that is JSON coded itself is the JSON body with one key per parameter`() throws {
            let input = Board.Keyed.Pin.Input(Board.Note(text: "tea"))
            let request = try Board.Keyed.Pin.route.request(for: input)

            #expect(request.target.reference == "/pin")
            #expect(request.content.map { String(decoding: $0.map(UInt8.init(bitPattern:)), as: UTF8.self) } == #"{"note":{"text":"tea"}}"#)
            #expect(try Board.Keyed.Pin.route.call(for: request) == input)
        }

        @Test
        func `an operation without input whose inputs are JSON coded is a POST to its path with no body`() throws {
            let request = try Board.Pair.Count.route.request(for: .init())

            #expect(request.method == .post)
            #expect(request.target.reference == "/count")
            #expect(request.content == nil)
            #expect(try Board.Pair.Count.route.call(for: request) == .init())
        }

        @Test(.hang)
        func `a client and a server with default routes answer each other`() async throws {
            let served = Board.Notes(
                pin: { (input: Board.Notes.Pin.Input) async throws(Board.Refused) -> Board.Note in
                    guard !input.text.isEmpty else { throw Board.Refused(reason: "empty") }
                    return Board.Note(text: input.text + "!")
                },
                clear: { (_: Board.Notes.Clear.Input) async throws(Board.Refused) in }
            )
            let client = Board.Notes(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                await HTTP.answer(request, with: served)
            })

            #expect(try await client.pin(Board.Note(text: "milk")) == Board.Note(text: "milk!"))
            await #expect(throws: Board.Refused(reason: "empty")) { try await client.pin(Board.Note(text: "")) }
            try await client.clear()
        }
    }
#endif
