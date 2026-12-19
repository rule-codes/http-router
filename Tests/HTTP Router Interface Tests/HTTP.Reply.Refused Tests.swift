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
    }
#endif
