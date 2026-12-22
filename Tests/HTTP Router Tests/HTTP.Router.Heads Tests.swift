import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Parser
import Serializer
import Testing

@Suite
struct `HTTP.Router.Heads Tests` {

    struct Marked: Coding, Sendable {

        typealias Input = HTTP.Router.Request

        typealias Output = String

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        let method: HTTP.Method

        let target: HTTP.Target

        init(_ method: HTTP.Method, _ path: String) throws {
            self.method = method
            self.target = try HTTP.Target(path)
        }

        func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> String {
            try HTTP.Method.Exact(method).parse(&input)
            try HTTP.Target.Exact(target).parse(&input)
            return "\(method) \(target.reference ?? "")"
        }

        func serialize(_ output: String, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try HTTP.Method.Exact(method).serialize((), into: &buffer)
            try HTTP.Target.Exact(target).serialize((), into: &buffer)
        }
    }

    private func read<Route: Parsing<HTTP.Router.Request, String, HTTP.Router.Error>>(
        _ route: Route,
        _ method: HTTP.Method,
        _ path: String
    ) throws -> String {
        var request = HTTP.Router.Request(method: method, target: try HTTP.Target(path))
        return try route.parse(&request)
    }

    @Test
    func `a HEAD request is read as the HEAD route when a GET route of the same path is tried first`() throws {
        let route = HTTP.Router.Heads(Coder.Choice.Two(try Marked(.get, "/x"), try Marked(.head, "/x"), absent: .mismatch))
        #expect(try read(route, .head, "/x") == "HEAD /x")
        #expect(try read(route, .get, "/x") == "GET /x")
    }

    @Test
    func `a HEAD request is read as the GET route when there is no HEAD route`() throws {
        let route = HTTP.Router.Heads(try Marked(.get, "/x"))
        #expect(try read(route, .head, "/x") == "GET /x")
    }

    @Test
    func `a GET request is never read as a HEAD route`() throws {
        let route = HTTP.Router.Heads(try Marked(.head, "/x"))
        #expect(throws: HTTP.Router.Error.mismatch) { try read(route, .get, "/x") }
    }

    @Test
    func `heads print a request as their route does`() throws {
        var request = HTTP.Router.Request.blank
        try HTTP.Router.Heads(try Marked(.get, "/x")).serialize("GET /x", into: &request)
        #expect(request.method == .get)
        #expect(request.target.reference == "/x")
    }

    @HTTP.Router.Builder<String>
    static func nested(_ first: Marked, _ second: Marked) -> some HTTP.Router.`Protocol`<String> {
        Self.block(first)
        Self.block(second)
    }

    @HTTP.Router.Builder<String>
    static func block(_ route: Marked) -> some HTTP.Router.`Protocol`<String> {
        route
    }

    @Test
    func `a route reads a HEAD request as a HEAD route in a later block before a GET route in an earlier one`() throws {
        let router = Self.nested(try Marked(.get, "/x"), try Marked(.head, "/x"))
        #expect(try HTTP.route(router, HTTP.Router.Request(method: .head, target: try HTTP.Target("/x"))) == "HEAD /x")
        #expect(try HTTP.route(router, HTTP.Router.Request(method: .get, target: try HTTP.Target("/x"))) == "GET /x")
    }

    @Test
    func `a route reads a HEAD request as the GET route of a composed router without a HEAD route`() throws {
        let router = Self.nested(try Marked(.get, "/x"), try Marked(.get, "/y"))
        #expect(try HTTP.route(router, HTTP.Router.Request(method: .head, target: try HTTP.Target("/y"))) == "GET /y")
    }
}
