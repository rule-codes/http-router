import Byte
import Coder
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

extension `HTTP.Body.Text Tests` {

    @Test
    func `octets that are no UTF-8 are no text`() {
        var octets = [Byte(bitPattern: 0xFF)]
        #expect(throws: HTTP.Body.Text.Error.encoding) { try HTTP.Body.Text().parse(&octets) }
        #expect(octets == [Byte(bitPattern: 0xFF)])
    }
}
