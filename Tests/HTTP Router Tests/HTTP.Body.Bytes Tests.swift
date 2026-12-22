import Byte
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Body.Bytes Tests` {

    @Test
    func `bytes are written as the content and no bytes as no content`() throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/raw"))

        HTTP.Body.Bytes().serialize([Byte(bitPattern: 97)], into: &request)
        #expect(request.content == [Byte(bitPattern: 97)])

        HTTP.Body.Bytes().serialize([], into: &request)
        #expect(request.content == nil)
    }
}
