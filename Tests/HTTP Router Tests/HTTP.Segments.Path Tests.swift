import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Path Tests` {

    @Test
    func `the path that remains is read as written, and the query stays`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/files/2024/a%20b/?page=2"))
        try HTTP.Segment("files").parse(&request)
        #expect(try HTTP.Segments.Path().parse(&request) == IETF.RFC.`3986`.URI.Path("/2024/a%20b/"))
        #expect(request.target.reference == "/?page=2")
    }

    @Test
    func `a path prints after the segments before it and reads back the same path`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/files"))
        let path = try IETF.RFC.`3986`.URI.Path("/2024/a%20b/")
        try HTTP.Segments.Path().serialize(path, into: &request)
        #expect(request.target.reference == "/files/2024/a%20b/")

        try HTTP.Segment("files").parse(&request)
        #expect(try HTTP.Segments.Path().parse(&request) == path)
    }

    @Test
    func `no segment left is the empty path, and a target without a path is a mismatch`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/files"))
        try HTTP.Segment("files").parse(&request)
        #expect(try HTTP.Segments.Path().parse(&request).isEmpty)

        var asterisk = HTTP.Router.Request(method: .options, target: .asterisk)
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Segments.Path().parse(&asterisk) }
    }
}
