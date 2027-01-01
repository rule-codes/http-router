#if Interface && JSON
    import Byte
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
    import Testing

    @Coded
    private struct Rejected: Swift.Error, Hashable, Sendable {
        var reason: String
    }

    extension Rejected: HTTP.Failure {

        static func unreachable(_ error: any Swift.Error) -> Self { .init(reason: "unreachable") }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .init(reason: "unreadable") }
    }

    private struct Mute: HTTP.Failure, JSON.Coded, Hashable {

        static var coder: some JSON.Coding<Self> {
            JSON.String().map(to: { _ in Mute() }, from: { (_: Mute) throws(JSON.Error) -> String in throw .unknown })
        }

        static func unreachable(_ error: any Swift.Error) -> Self { .init() }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .init() }
    }

    private enum Closed: String, HTTP.Failure, JSON.Coded, CaseIterable {
        case full
        case away

        static var refusal: HTTP.Reply.Refused<Self> { .init { closed in closed == .full ? .conflict : .serviceUnavailable } }

        static func unreachable(_ error: any Swift.Error) -> Self { .away }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .away }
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

        @Test(arguments: [nil, "<html>"] as [String?])
        func `an error without a body, or with another body, is malformed`(text: String?) {
            var response = HTTP.Router.Response(status: .badRequest)
            response.content = text.map { $0.utf8.map(Byte.init(bitPattern:)) }
            #expect(throws: HTTP.Router.Error.malformed) { try Rejected.refusal.parse(&response) }
        }

        @Test
        func `a failure that interrupts a stream is itself, whatever status it states`() {
            #expect(Closed.interrupted(by: "\"full\"".utf8.map(Byte.init(bitPattern:))) == .full)
            #expect(Closed.interrupted(by: "<html>".utf8.map(Byte.init(bitPattern:))) == .away)
        }

        @Test
        func `a failure is written in the place of the content that stood there`() throws {
            var response = HTTP.Router.Response(status: .ok)
            response.headers.append(try HTTP.Field(name: "Content-Type", value: "text/plain"))
            try Rejected.refusal.serialize(Rejected(reason: "full"), into: &response)
            #expect(response.headers.map(\.description) == ["Content-Type: application/json"])
        }

        @Test
        func `a failure its coder refuses is not written`() {
            var response = HTTP.Router.Response(status: .ok)
            #expect(throws: HTTP.Router.Error.unprintable) { try Mute.refusal.serialize(Mute(), into: &response) }
            #expect(response.status == .ok)
        }
    }
#endif
