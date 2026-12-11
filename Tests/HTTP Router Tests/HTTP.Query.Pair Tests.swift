import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Query.Pair Tests` {

    static func request(_ target: String) throws -> HTTP.Router.Request {
        HTTP.Router.Request(method: .post, target: try HTTP.Target(target))
    }

    @Test
    func `a fixed pair is printed after the query that is there`() throws {
        var request = try Self.request("/videos?a=1")
        try HTTP.Query.Pair("action", "initializeUpload").serialize((), into: &request)
        #expect(request.target.reference == "/videos?a=1&action=initializeUpload")
    }

    @Test
    func `a fixed pair is read and removed, and the rest of the query stays`() throws {
        var request = try Self.request("/videos?action=initializeUpload&a=1")
        try HTTP.Query.Pair("action", "initializeUpload").parse(&request)
        #expect(request.target.reference == "/videos?a=1")
    }

    @Test
    func `a pair of the same name with another value is a mismatch`() throws {
        var request = try Self.request("/videos?action=finalizeUpload")
        #expect(throws: HTTP.Router.Error.mismatch) {
            try HTTP.Query.Pair("action", "initializeUpload").parse(&request)
        }
    }
}
