import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Header.Exact Tests` {

    static let accept = HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))

    static func request(_ fields: [HTTP.Field] = []) throws -> HTTP.Router.Request {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/events"))
        for field in fields { request.headers.append(field) }
        return request
    }

    @Test
    func `a fixed field is printed in place of a field of its name`() throws {
        var request = try Self.request([HTTP.Field(name: .accept, value: .init(unchecked: "application/json"))])
        try Self.accept.serialize((), into: &request)
        #expect(request.headers[.accept].map(\.text) == ["text/event-stream"])
    }

    @Test
    func `a fixed field is read and removed`() throws {
        var request = try Self.request([HTTP.Field(name: .accept, value: .init(unchecked: "text/event-stream"))])
        try Self.accept.parse(&request)
        #expect(request.headers[.accept].isEmpty)
    }

    @Test
    func `an absent field, or one with another value, is a mismatch`() throws {
        var absent = try Self.request()
        #expect(throws: HTTP.Router.Error.mismatch) { try Self.accept.parse(&absent) }
        var other = try Self.request([HTTP.Field(name: .accept, value: .init(unchecked: "application/json"))])
        #expect(throws: HTTP.Router.Error.mismatch) { try Self.accept.parse(&other) }
    }

    @Test
    func `a value of other octets that reads as the same text is a mismatch`() throws {
        let exact = HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "\u{FFFD}"))
        var request = try Self.request([HTTP.Field(name: .accept, value: .init(received: [Byte(bitPattern: 0xFF)]))])
        #expect(throws: HTTP.Router.Error.mismatch) { try exact.parse(&request) }
    }
}
