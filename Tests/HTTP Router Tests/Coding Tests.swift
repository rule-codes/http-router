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
}
