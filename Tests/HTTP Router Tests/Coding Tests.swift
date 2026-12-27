import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Parser
import Serializer
import Testing

@Suite
struct `Coding Tests` {

    struct Lent: Coding {
        var body:
            some Coding
                & Parsing<HTTP.Router.Request, Void, HTTP.Router.Error>
                & Serializing<Void, HTTP.Router.Request, HTTP.Router.Error>
        {
            return HTTP.Segment("lent")
        }
    }

    @Test
    func `a router that stores nothing reads a request before it has printed one`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/lent/rest"))
        try Lent().parse(&request)
        #expect(request.target.reference == "/rest")
    }

    struct Named: Coding {
        let name: String

        var body:
            some Coding
                & Parsing<HTTP.Router.Request, Void, HTTP.Router.Error>
                & Serializing<Void, HTTP.Router.Request, HTTP.Router.Error>
        {
            return HTTP.Segment(name)
        }
    }

    @Test
    func `routers of one type that store different values each keep their own`() throws {
        for name in ["a", "b"] {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/"))
            try Named(name: name).serialize((), into: &request)
            #expect(request.target.reference == "/\(name)")
            try Named(name: name).parse(&request)
            #expect(request.target.reference == "/")
        }
    }
}
