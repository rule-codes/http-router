#if Interface && JSON && Form && Bearer
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_6750
    import IETF_RFC_9110
    import Secret
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private enum Denied: Swift.Error, Equatable {

        case denied

        struct Coder: Coding {
            var body:
                some Coding
                    & Parsing<ArraySlice<Byte>, Denied, Swift.String.Coder.Error>
                    & Serializing<Denied, [Byte], Swift.String.Coder.Error>
            {
                return Swift.String.Coder().map(
                    to: { _ in Denied.denied },
                    from: { _ in "denied" }
                )
            }
        }
    }

    private enum Stopped: Swift.Error, Equatable {

        case unknown

        case closed

        struct Coder: Coding {
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Stopped {
                input.status == .serviceUnavailable ? .closed : .unknown
            }

            func serialize(_ output: Stopped, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                if output == .closed { buffer.status = .serviceUnavailable }
                buffer.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "text/plain")))
            }
        }
    }

    private final class Seen: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let kept = Mutex<[String]>([])
    }

    @Suite(.hang)
    struct `Admission Tests` {

        private func ping(bearer: String?) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/ping"))
            if let bearer {
                request.headers.append(HTTP.Field(name: .authorization, value: .init(unchecked: "Bearer \(bearer)")))
            }
            return request
        }

        private func answer(_ request: HTTP.Router.Request, seen: Seen) async -> HTTP.Router.Response {
            await HTTP.answer(
                request,
                admitting: { (bearer: IETF.RFC.`6750`.Bearer?) async throws(Denied) -> String in
                    guard let bearer, bearer.token == "ada-token" else { throw .denied }
                    return "ada"
                },
                refusing: Denied.Coder(),
                with: { (identity: String) in
                    Shop.API(ping: { _ in seen.kept.withLock { $0.append(identity) } }, orders: .holding([]))
                }
            )
        }

        @Test(arguments: [
            ("shared", "shared", true), ("other", "shared", false), (nil, "shared", false), ("", "", false),
        ])
        func `a shared secret admits the bearer of the same non-empty token alone`(bearer: String?, secret: String, admitted: Bool) async throws {
            let seen = Seen()
            let response = await HTTP.answer(
                try ping(bearer: bearer),
                admitting: Secret.Token(secret),
                otherwise: Stopped.closed,
                refusing: Stopped.Coder(),
                with: Shop.API(ping: { _ in seen.kept.withLock { $0.append("reached") } }, orders: .holding([]))
            )
            #expect(response.status.isSuccessful == admitted)
            #expect(seen.kept.withLock { $0 } == (admitted ? ["reached"] : []))
        }

        @Test
        func `an admitted request reaches the witness made for who is asking`() async throws {
            let seen = Seen()
            let response = await answer(try ping(bearer: "ada-token"), seen: seen)
            #expect(response.status.isSuccessful)
            #expect(seen.kept.withLock { $0 } == ["ada"])
        }

        @Test
        func `an admitted request for a stream is answered in parts, and a refused one whole`() async throws {
            var asked = try Shop.API.router.request(for: .orders(.watch(id: "o1")))
            let shop = Shop.API(ping: { _ in }, orders: .holding([]))
            let refused = await HTTP.answer(
                streaming: asked,
                admitting: Secret.Token("shared"),
                otherwise: Stopped.closed,
                refusing: Stopped.Coder(),
                with: shop
            )
            #expect(refused.left?.status == .serviceUnavailable)
            asked.headers.append(HTTP.Field(name: .authorization, value: .init(unchecked: "Bearer shared")))
            let admitted = await HTTP.answer(
                streaming: asked,
                admitting: Secret.Token("shared"),
                otherwise: Stopped.closed,
                refusing: Stopped.Coder(),
                with: shop
            )
            #expect(admitted.right?.status == .ok)
        }

        @Test(arguments: [nil, "other-token"])
        func `a refused request is answered 401 with the reason and reaches no witness`(bearer: String?) async throws {
            let seen = Seen()
            let response = await answer(try ping(bearer: bearer), seen: seen)
            #expect(response.status == .unauthorized)
            #expect(response.content == Swift.Array("denied".utf8).map(Byte.init(bitPattern:)))
            #expect(seen.kept.withLock { $0 }.isEmpty)
        }

        @Test(arguments: [(nil, HTTP.Status.unauthorized), ("late", .serviceUnavailable)])
        func `a refusal written as a response is answered 401 with its fields, unless it states a status of its own`(bearer: String?, status: HTTP.Status) async throws {
            let response = await HTTP.answer(
                try ping(bearer: bearer),
                admitting: { (bearer: IETF.RFC.`6750`.Bearer?) async throws(Stopped) in throw bearer == nil ? .unknown : .closed },
                refusing: Stopped.Coder(),
                with: { (_: Void) in Shop.API(ping: { _ in Issue.record("a refused request reached the witness") }, orders: .holding([])) }
            )
            #expect(response.status == status)
            #expect(response.headers[.contentType].map(\.description) == ["text/plain"])
        }

        @Test
        func `a refusal that cannot be written is still answered 401`() async throws {
            let response = await HTTP.answer(
                try ping(bearer: nil),
                admitting: { (_: IETF.RFC.`6750`.Bearer?) async throws(Shop.Failure) in throw .offline },
                refusing: Shop.Failure.refusal,
                with: { (_: Void) in Shop.API.holding([]) }
            )
            #expect(response == HTTP.Router.Response(status: .unauthorized))
        }

        @Test
        func `an admitted request whose answer cannot be written is an internal error`() async throws {
            let response = await HTTP.answer(
                try ping(bearer: "ada-token"),
                admitting: { (_: IETF.RFC.`6750`.Bearer?) async throws(Shop.Failure) in },
                refusing: Shop.Failure.refusal,
                with: { (_: Void) in Shop.API(ping: { _ throws(Shop.Failure) in throw .offline }, orders: .holding([])) }
            )
            #expect(response.status == .internalServerError)
        }
    }

    @Suite(.hang)
    struct `Gating Tests` {

        private static let pen = Shop.Order(id: "o1", item: "pen", count: 2, giftNote: nil)

        private func request(_ method: HTTP.Method, _ target: String, bearer: String?) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: method, target: try HTTP.Target(target))
            if let bearer {
                request.headers.append(HTTP.Field(name: .authorization, value: .init(unchecked: "Bearer \(bearer)")))
            }
            return request
        }

        private func answer(_ request: HTTP.Router.Request, seen: Seen) async -> HTTP.Router.Response {
            await HTTP.answer(
                request,
                gating: { (call: Shop.API.Call) in
                    switch call {
                    case .ping, .orders(.cancel): true
                    default: false
                    }
                },
                admitting: { (bearer: IETF.RFC.`6750`.Bearer?) async throws(Denied) -> String in
                    guard let bearer, bearer.token == "ada-token" else { throw .denied }
                    return "ada"
                },
                refusing: Denied.Coder(),
                with: { (identity: String?) in
                    Shop.API(
                        ping: { _ in seen.kept.withLock { $0.append(identity ?? "anyone") } },
                        orders: .holding([Self.pen])
                    )
                }
            )
        }

        @Test
        func `a gated operation with a valid token reaches the witness made for who is asking`() async throws {
            let seen = Seen()
            let ping = await answer(try request(.get, "/ping", bearer: "ada-token"), seen: seen)
            #expect(ping.status.isSuccessful)
            #expect(seen.kept.withLock { $0 } == ["ada"])
            let cancel = await answer(try request(.delete, "/orders/o1", bearer: "ada-token"), seen: seen)
            #expect(cancel.status.isSuccessful)
        }

        @Test(arguments: [nil, "other-token"])
        func `a gated operation without a valid token is answered 401 and reaches no witness`(bearer: String?) async throws {
            let seen = Seen()
            let ping = await answer(try request(.get, "/ping", bearer: bearer), seen: seen)
            #expect(ping.status == .unauthorized)
            #expect(ping.content == Swift.Array("denied".utf8).map(Byte.init(bitPattern:)))
            #expect(seen.kept.withLock { $0 }.isEmpty)
            let cancel = await answer(try request(.delete, "/orders/o1", bearer: bearer), seen: seen)
            #expect(cancel.status == .unauthorized)
        }

        @Test
        func `an operation that is not gated is answered without a token`() async throws {
            let seen = Seen()
            let list = await answer(try request(.get, "/orders", bearer: nil), seen: seen)
            #expect(list.status.isSuccessful)
            #expect(text(list.content).contains("pen"))
        }

        @Test
        func `a request for no operation is answered 404 without a token`() async throws {
            let seen = Seen()
            let none = await answer(try request(.get, "/nowhere", bearer: nil), seen: seen)
            #expect(none.status == .notFound)
        }
    }
#endif
