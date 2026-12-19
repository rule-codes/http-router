#if Interface && JSON && Form && Bearer
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_6750
    import IETF_RFC_9110
    import Synchronization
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

    private final class Seen: Sendable {
        let kept = Mutex<[String]>([])
    }

    @Suite(.timeLimit(.minutes(1)))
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

        @Test
        func `an admitted request reaches the witness made for who is asking`() async throws {
            let seen = Seen()
            let response = await answer(try ping(bearer: "ada-token"), seen: seen)
            #expect(response.status.isSuccessful)
            #expect(seen.kept.withLock { $0 } == ["ada"])
        }

        @Test(arguments: [nil, "other-token"])
        func `a refused request is answered 401 with the reason and reaches no witness`(bearer: String?) async throws {
            let seen = Seen()
            let response = await answer(try ping(bearer: bearer), seen: seen)
            #expect(response.status == .unauthorized)
            #expect(response.content == Swift.Array("denied".utf8).map(Byte.init(bitPattern:)))
            #expect(seen.kept.withLock { $0 }.isEmpty)
        }
    }
#endif
