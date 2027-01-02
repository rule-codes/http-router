import Byte
import Coder
import HTTP
import HTTP_Router
import HTTP_Router_Test_Support
import IANA_Media_Types
import IETF_RFC_9110
import Testing

struct UTF8Text: HTTP.Body.Coder.`Protocol` {
    typealias Input = [Byte]
    typealias Buffer = [Byte]
    typealias Output = String
    typealias Failure = Never
    typealias Body = Never

    static var contentType: HTTP.MediaType { .plain.utf8 }

    func parse(_ input: inout [Byte]) -> String {
        let text = String(decoding: input, as: UTF8.self)
        input = []
        return text
    }

    func serialize(_ output: String, into buffer: inout [Byte]) {
        buffer.append(utf8: output)
    }
}

struct Refusing: HTTP.Body.Coder.`Protocol` {
    struct Refused: Swift.Error, Equatable {
        let value: String
    }

    typealias Input = [Byte]
    typealias Buffer = [Byte]
    typealias Output = String
    typealias Failure = Refused
    typealias Body = Never

    static var contentType: HTTP.MediaType { HTTP.MediaType(type: .application, subtype: .refusing) }

    func parse(_ input: inout [Byte]) throws(Refused) -> String {
        throw Refused(value: "parse")
    }

    func serialize(_ output: String, into buffer: inout [Byte]) throws(Refused) {
        buffer.append(utf8: output)
        if output == "refuse" { throw Refused(value: output) }
    }
}

@Suite
struct `HTTP.Body.Coder Tests` {

    @Test
    func `a body coder reads back what it writes`() {
        #expect(HTTP.Router.Laws.encodes(UTF8Text(), "held"))
    }

    @Test
    func `a coded body writes the encoded bytes and the coder's content type`() throws {
        var request = HTTP.Router.Request(method: .post, target: .asterisk)
        try HTTP.Body.Coded(UTF8Text()).serialize("héllo", into: &request)
        #expect(request.content == [Byte](utf8: "héllo"))
        #expect(request.headers[.contentType].map(\.text) == [UTF8Text.contentType.description])
        #expect(UTF8Text.contentType.description.contains("charset=utf-8"))
    }

    @Test
    func `a coded body replaces an existing content type`() throws {
        var request = HTTP.Router.Request(method: .post, target: .asterisk)
        request.headers.append(try IETF.RFC.`9110`.Field(contentType: .octetStream))
        try HTTP.Body.Coded(UTF8Text()).serialize("x", into: &request)
        #expect(request.headers[.contentType].map(\.text) == [UTF8Text.contentType.description])
    }

    @Test
    func `default decode and encode delegate to parse and serialize`() {
        var buffer: [Byte] = []
        let mediaType = UTF8Text().encode("round trip", into: &buffer)
        #expect(mediaType == UTF8Text.contentType)
        var input = buffer
        #expect(UTF8Text().decode(&input, as: mediaType) == "round trip")
        #expect(input.isEmpty)
    }

    @Test
    func `a coded body whose coder fails is unprintable`() {
        var request = HTTP.Router.Request(method: .post, target: .asterisk)
        #expect(throws: HTTP.Router.Error.unprintable) {
            try HTTP.Body.Coded(Refusing()).serialize("refuse", into: &request)
        }
    }

    @Test
    func `a coded body leaves the request unchanged when encoding fails`() throws {
        var request = HTTP.Router.Request(method: .post, target: .asterisk)
        try HTTP.Body.Coded(UTF8Text()).serialize("kept", into: &request)
        let before = request
        #expect(throws: HTTP.Router.Error.unprintable) {
            try HTTP.Body.Coded(Refusing()).serialize("refuse", into: &request)
        }
        #expect(request.content == before.content)
        #expect(request.headers[.contentType].map(\.text) == before.headers[.contentType].map(\.text))
    }
}

extension HTTP.MediaType.Name {
    static let refusing = Self(__unchecked: (), rawValue: "x-refusing")
}
