import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segment.Unprintable Tests` {

    @Test
    func `a value that is allowed to stand as it is, and is no path, is not written`() {
        var request = HTTP.Router.Request(method: .get, target: .asterisk)
        let segment = HTTP.Segment.Value<String>(allowing: .pathSegment.union(IETF.RFC.`3986`.ByteSet(ascii: " ")))

        #expect(throws: HTTP.Router.Error.unprintable) { try segment.serialize("a b", into: &request) }
        #expect(request.target == .asterisk)
    }

    @Test
    func `a path without a root stays without one as its segments are read`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("urn:a/b"))

        try HTTP.Segment("a").parse(&request)

        #expect(request.target.reference == "b")
    }
}
