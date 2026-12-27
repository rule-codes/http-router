import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Target.Rest Tests` {

    static func request(_ target: String) throws -> HTTP.Router.Request {
        HTTP.Router.Request(method: .post, target: try HTTP.Target(target))
    }

    @Test
    func `the rest of a target is read as it was sent, with its query, and nothing is left`() throws {
        var request = try Self.request("/v2/publish/https://example.com:8443/a%20b/hook?a=b&c=%2F")
        try HTTP.Segments("v2/publish").parse(&request)
        let rest = try HTTP.Target.Rest<String>().parse(&request)
        #expect(rest == "https://example.com:8443/a%20b/hook?a=b&c=%2F")
        #expect(request.target.reference == "/")
    }

    @Test
    func `the rest of a target is printed as it is, after the path that is there`() throws {
        var request = try Self.request("/v2/publish")
        try HTTP.Target.Rest<String>().serialize("https://example.com:8443/a%20b/hook?a=b&c=%2F", into: &request)
        #expect(request.target.reference == "/v2/publish/https://example.com:8443/a%20b/hook?a=b&c=%2F")
    }

    @Test
    func `no rest is a mismatch`() throws {
        var request = try Self.request("/v2/publish")
        try HTTP.Segments("v2/publish").parse(&request)
        #expect(throws: HTTP.Router.Error.mismatch) {
            try HTTP.Target.Rest<String>().parse(&request)
        }
    }

    @Test
    func `fields of one prefix are read without it and removed, whatever their case, and printed with it`() throws {
        var request = try Self.request("/")
        request.headers.append(HTTP.Field(name: .init(unchecked: "upstash-forward-X-One"), value: .init(unchecked: "1")))
        request.headers.append(HTTP.Field(name: .init(unchecked: "Upstash-Method"), value: .init(unchecked: "PUT")))
        let part = HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "Upstash-Forward-")
        let fields = try part.parse(&request)
        #expect(fields == [HTTP.Field(name: .init(unchecked: "X-One"), value: .init(unchecked: "1"))])
        #expect(request.headers.count == 1)
        try part.serialize(fields, into: &request)
        #expect(request.headers[.init(unchecked: "Upstash-Forward-X-One")].first?.text == "1")
    }

    @Test
    func `a body of any media type is read as its bytes, and no body is no bytes`() throws {
        var request = try Self.request("/")
        #expect(HTTP.Body.Bytes().parse(&request) == [])
        request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/json")))
        request.content = [Byte(bitPattern: 123), Byte(bitPattern: 125)]
        #expect(HTTP.Body.Bytes().parse(&request) == [Byte(bitPattern: 123), Byte(bitPattern: 125)])
        #expect(request.content == nil)
        #expect(request.headers[.contentType].first?.text == "application/json")
    }
}

extension `HTTP.Target.Rest Tests` {

    @Test
    func `a rest that does not fit is malformed, and one that is no reference is not printed`() throws {
        var request = asking(try HTTP.Target("/a/b"))
        #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Target.Rest<Int>().parse(&request) }
        try HTTP.Target.Rest<String>().serialize("c", into: &request)
        #expect(request.target.reference == "/a/b/c")
        #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Target.Rest<String>().serialize("d?e f", into: &request) }
        var queried = asking(try HTTP.Target("/a?b=c"))
        #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Target.Rest<String>().serialize("d", into: &queried) }
        #expect(queried.target.reference == "/a?b=c")
    }
}
