#if Interface && JSON && Form
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Interface
    import Operation
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `HTTP.Router.call Tests` {
        typealias Signs = [String: Maze.Sign]

        static let answered: [(signs: Signs, name: String, call: Maze.API.Call)] = [
            (["enter": .open], "enter", .enter()),
            (["leave": .open], "leave", .leave()),
            (["left": .open], "left", .left(.turn())),
            (["right": .open], "right", .right(.turn())),
            (["enter": .open, "leave": .open, "left": .open], "enter", .enter()),
            (["enter": .refused, "leave": .open], "leave", .leave()),
            (["enter": .refused, "leave": .refused, "left": .open], "left", .left(.turn())),
            (["left": .refused, "right": .open], "right", .right(.turn())),
        ]

        static let refused: [(signs: Signs, name: String)] = [
            (["enter": .refused], "enter"),
            (["leave": .refused], "leave"),
            (["left": .refused], "left"),
            (["right": .refused], "right"),
            (["enter": .refused, "leave": .refused], "enter"),
            (["leave": .refused, "left": .refused], "leave"),
            (["left": .refused, "right": .refused], "left"),
        ]

        static let malformed: [Signs] = [
            ["enter": .malformed, "leave": .open],
            ["enter": .refused, "leave": .malformed, "left": .open],
            ["left": .malformed, "right": .open],
            ["left": .refused, "right": .malformed],
            ["leave": .refused, "left": .malformed],
        ]
    }

    extension `HTTP.Router.call Tests` {

        @Test(arguments: answered)
        func `the first operation that reads a request answers it`(signs: Signs, name: String, call: Maze.API.Call) async throws {
            let request = Maze.request(signs)

            #expect(try Maze.API.router.call(for: request) == call)
            #expect(await HTTP.answer(request, with: Maze.api).headers[.receiptNumber].map(\.text) == [name])
            #expect(try await Maze.API.response(to: request, with: Maze.api)?.status == .ok)
            #expect(try await Maze.API.response(to: call, with: Maze.api)?.headers[.receiptNumber].map(\.text) == [name])
        }

        @Test(arguments: refused)
        func `a request that every operation refuses has the first refusal`(signs: Signs, name: String) async throws {
            let request = Maze.request(signs)

            #expect(throws: Maze.Door(name: name).refusal) { try Maze.API.router.call(for: request) }
            let answer = await HTTP.answer(request, with: Maze.api)
            #expect(answer.status == .badRequest)
            #expect(answer.headers[.contentType].map(\.text) == ["text/plain; charset=utf-8"])
            #expect(text(answer.content) == "header \(name): expected an open door")
            #expect(try await Maze.API.response(to: request, with: Maze.api) == nil)
        }

        @Test(arguments: malformed)
        func `a malformed request is not offered to the operations after it`(signs: Signs) async throws {
            let request = Maze.request(signs)

            #expect(throws: HTTP.Router.Error.malformed) { try Maze.API.router.call(for: request) }
            await #expect(throws: HTTP.Router.Error.malformed) { try await Maze.API.response(to: request, with: Maze.api) }
            let answer = await HTTP.answer(request, with: Maze.api)
            #expect(answer.status == .badRequest)
            #expect(answer.content == nil)
        }

        @Test
        func `a request no operation reads has no answer`() async throws {
            let request = Maze.request([:])

            #expect(throws: HTTP.Router.Error.mismatch) { try Maze.API.router.call(for: request) }
            #expect(try await Maze.API.response(to: request, with: Maze.api) == nil)
            #expect(await HTTP.answer(request, with: Maze.api).status == .notFound)
        }

        @Test
        func `a route without a path is written to the root`() throws {
            for call in [Maze.API.Call.enter(), .leave(), .left(.turn()), .right(.turn())] {
                let request = try Maze.API.router.request(for: call)
                #expect(request.target.reference == "/")
                #expect(try Maze.API.router.call(for: request) == call)
            }
        }
    }

    extension `HTTP.Router.call Tests` {
        typealias List = Interface.Cons<Maze.API.Enter, Interface.Cons<Maze.API.Leave, Interface.Empty<Maze.API>>>

        @Test
        func `a list with an operation after its first is walked in order`() async throws {
            func name(_ signs: Signs) async throws(HTTP.Router.Error) -> String? {
                try await List.answer(to: Maze.request(signs), with: Maze.api)?.left?.headers[.receiptNumber].first?.text
            }
            #expect(try await name(["leave": .open]) == "leave")
            #expect(try await name(["enter": .refused, "leave": .open]) == "leave")
            #expect(try await name([:]) == nil)
            await #expect(throws: Maze.Door(name: "enter").refusal) { try await name(["enter": .refused]) }
            await #expect(throws: Maze.Door(name: "enter").refusal) { try await name(["enter": .refused, "leave": .refused]) }
            await #expect(throws: HTTP.Router.Error.malformed) { try await name(["enter": .malformed, "leave": .open]) }
            #expect(try await List.answer(to: .leave(), with: Maze.api)?.left?.headers[.receiptNumber].first?.text == "leave")
            #expect(try await List.answer(to: .left(.turn()), with: Maze.api) == nil)
        }

        @Test
        func `a list of operations hands the calls after its first on, read and written`() throws {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            #expect(try List.request(for: .leave(), into: &request))
            #expect(try List.call(strictly: &request) == .leave())
            #expect(try !List.request(for: .left(.turn()), into: &request))
        }
    }

    extension `HTTP.Router.call Tests` {
        typealias Children = Interface.Cons<Maze.API.Structure.left, Interface.Cons<Maze.API.Structure.right, Interface.Empty<Maze.API>>>

        @Test
        func `a list of children hands the calls after its first on, read, written and answered`() async throws {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            #expect(try Children.request(for: .right(.turn()), into: &request))
            #expect(try Children.call(strictly: &request) == .right(.turn()))
            #expect(try !Children.request(for: .enter(), into: &request))
            #expect(try await Children.answer(to: Maze.request(["right": .open]), in: Maze.api)?.left?.headers[.receiptNumber].first?.text == "right")
            #expect(try await Children.answer(to: .right(.turn()), in: Maze.api)?.left?.headers[.receiptNumber].first?.text == "right")
            #expect(try await Children.answer(to: .enter(), in: Maze.api) == nil)
            #expect(try await Children.answer(to: Maze.request([:]), in: Maze.api) == nil)
            await #expect(throws: Maze.Door(name: "left").refusal) {
                try await Children.answer(to: Maze.request(["left": .refused, "right": .refused]), in: Maze.api)
            }
            await #expect(throws: HTTP.Router.Error.malformed) {
                try await Children.answer(to: Maze.request(["left": .refused, "right": .malformed]), in: Maze.api)
            }
        }
    }

    private struct Unlisted: Interface.Structured {

        enum Call: Operation.Coproduct, Hashable {
            case wait

            static var cases: Void { () }

            static func run(_ owner: Unlisted, _ call: consuming Self) async {}
        }

        enum Structure: Interface.Table {
            typealias Owner = Unlisted
            typealias Operations = Interface.Empty<Unlisted>
            typealias Members = Interface.Empty<Unlisted>
        }

        init(functions: Void, children: Void) {}
    }

    extension `HTTP.Router.call Tests` {

        @Test
        func `a call of an operation that its interface does not list is not written`() {
            #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Router.Calls<Unlisted>().request(for: .wait) }
        }
    }
#endif
