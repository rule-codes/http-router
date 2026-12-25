import Byte
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Body.Text Tests` {

    @Test
    func `a text body is sent as plain text and read back`() throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/markdown"))
        let body = HTTP.Body.Coded(HTTP.Body.Text())

        try body.serialize("**bold** ü", into: &request)

        #expect(request.headers[.contentType].first?.text == "text/plain")
        #expect(try body.parse(&request) == "**bold** ü")
    }
}
