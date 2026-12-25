import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Address Tests` {

    static func sent(_ value: String) throws -> HTTP.Router.Request {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/v2/publish"))
        try HTTP.Segments.Address<String>().serialize(value, into: &request)
        return request
    }
}

extension `HTTP.Segments.Address Tests` {

    @Test(
        arguments: [
            "https://example.com/hook?a=b",
            "https://example.com/hook?a=b&c=%26&d",
            "https://example.com/a%20b/",
            "my-url-group",
        ]
    )
    func `an address is sent as it is, its query as the request's query, and read back`(address: String) throws {
        let request = try Self.sent(address)
        var input = HTTP.Router.Request(method: .post, target: try HTTP.Target(try #require(request.target.reference)))
        try HTTP.Segment("v2").parse(&input)
        try HTTP.Segment("publish").parse(&input)

        #expect(request.target.reference == "/v2/publish/" + address)
        #expect(try HTTP.Segments.Address<String>().parse(&input) == address)
    }

    @Test
    func `what may not stand in an address is encoded`() throws {
        let request = try Self.sent("https://example.com/a b?c=d e#f")

        #expect(request.target.reference == "/v2/publish/https://example.com/a%20b?c=d%20e%23f")
    }
}
