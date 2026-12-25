import Byte
import Coder
import HTTP
import HTTP_Router
import IANA_Media_Types
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Body.Media Tests` {

    @Test(arguments: [HTTP.MediaType.plain, .octetStream])
    func `bytes are written with their media type and read back`(type: HTTP.MediaType) throws {
        let media = HTTP.Body.Media([0x68, 0x69].map { Byte(bitPattern: $0) }, as: type)
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/publish"))
        let part = HTTP.Body.Media.Coder()

        try part.serialize(media, into: &request)

        #expect(request.headers[.contentType].map(\.text) == [type.description])
        #expect(try part.parse(&request) == media)
        #expect(request.content == nil)
    }

    @Test
    func `a request without a content type holds octets`() throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/publish"))
        #expect(try HTTP.Body.Media.Coder().parse(&request) == HTTP.Body.Media([]))
    }
}
