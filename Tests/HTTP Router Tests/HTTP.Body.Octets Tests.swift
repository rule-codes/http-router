import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Body.Octets Tests` {

    @Test
    func `octets are the body as they are, as application octet-stream, and read back the same`() throws {
        let body = HTTP.Body.Coded(HTTP.Body.Octets())
        let octets: [Byte] = [0, 1, 254, 255].map { Byte(bitPattern: $0 as UInt8) }
        var request = HTTP.Router.Request(method: .put, target: try HTTP.Target("/part"))
        try body.serialize(octets, into: &request)

        #expect(request.content == octets)
        #expect(request.headers[.contentType].map(\.rawValue) == ["application/octet-stream"])
        #expect(try body.parse(&request) == octets)
        #expect(request.content == nil)
    }
}
