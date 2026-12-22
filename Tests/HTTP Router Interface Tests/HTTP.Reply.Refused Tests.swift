#if Interface && JSON
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros
    import Testing

    @Coded
    private struct Rejected: Swift.Error, Hashable, Sendable {
        var reason: String
    }

    extension Rejected: HTTP.Failure {

        static func unreachable(_ error: any Swift.Error) -> Self { .init(reason: "unreachable") }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .init(reason: "unreadable") }
    }

    @Suite
    struct `HTTP.Reply.Refused Tests` {

        @Test
        func `a failure without a refusal is an error status with a JSON body`() throws {
            var response = HTTP.Router.Response.blank
            try Rejected.refusal.serialize(Rejected(reason: "full"), into: &response)

            #expect(response.status == .badRequest)
            #expect(try Rejected.refusal.parse(&response) == Rejected(reason: "full"))
        }

        @Test
        func `a refusal of a stated status is written with it and read only at it`() throws {
            let refusal = HTTP.Reply.Refused<Rejected>(status: { rejected in rejected.reason == "full" ? .conflict : .badRequest })

            var response = HTTP.Router.Response.blank
            try refusal.serialize(Rejected(reason: "full"), into: &response)
            #expect(response.status == .conflict)

            var other = response
            other.status = .badRequest
            #expect(throws: HTTP.Router.Error.malformed) { try refusal.parse(&other) }
            #expect(try Rejected.refusal.parse(&other) == Rejected(reason: "full"))

            #expect(try refusal.parse(&response) == Rejected(reason: "full"))
            #expect(response.content == nil)

            var success = HTTP.Router.Response(status: .ok)
            #expect(throws: HTTP.Router.Error.mismatch) { try refusal.parse(&success) }
        }
    }
#endif
