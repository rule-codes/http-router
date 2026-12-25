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
        #expect(request.headers[.contentType].map(\.text) == ["application/octet-stream"])
        #expect(try body.parse(&request) == octets)
        #expect(request.content == nil)
    }
}

extension `HTTP.Body.Octets Tests` {

    @Test
    func `an archive is sent and read as application x-tar`() throws {
        let body = HTTP.Body.Coded(HTTP.Body.Octets.tar)
        let octets: [Byte] = [0, 1].map { Byte(bitPattern: $0 as UInt8) }
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/images/load"))
        try body.serialize(octets, into: &request)

        #expect(request.headers[.contentType].map(\.text) == ["application/x-tar"])
        #expect(try body.parse(&request) == octets)
    }
}

extension `HTTP.Body.Octets Tests` {

    @Test
    func `a media type given by its names is the content type the body is sent as`() throws {
        let body = HTTP.Body.Coded(HTTP.Body.Octets(type: "application", subtype: "vnd.ipld.car"))
        let octets: [Byte] = [0, 1].map { Byte(bitPattern: $0 as UInt8) }
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/repo"))
        try body.serialize(octets, into: &request)

        #expect(request.headers[.contentType].map(\.text) == ["application/vnd.ipld.car"])
        #expect(try body.parse(&request) == octets)
    }
}
