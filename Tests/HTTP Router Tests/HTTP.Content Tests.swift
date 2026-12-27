import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Content Tests` {

    @Test
    func `content that its coder does not read is malformed`() throws {
        var request = try posting(content: "x")
        #expect(throws: HTTP.Router.Error.malformed) {
            try HTTP.Content<HTTP.Router.Request, Swift.String.Coder.Lossless<Int>>(.init()).parse(&request)
        }
        #expect(request.content == bytes("x"))
    }
}
