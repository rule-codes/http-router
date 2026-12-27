import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Parser
import Serializer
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

    struct First: Coding {

        typealias Input = ArraySlice<Byte>
        typealias Output = Byte?
        typealias Buffer = [Byte]
        typealias Failure = Never
        typealias Body = Never

        func parse(_ input: inout ArraySlice<Byte>) -> Byte? { input.popFirst() }

        func serialize(_ output: Byte?, into buffer: inout [Byte]) { if let output { buffer.append(output) } }
    }

    @Test
    func `content of which something is left is malformed`() throws {
        let content = HTTP.Content<HTTP.Router.Request, First>(First())
        var request = try posting(content: "xy")
        #expect(throws: HTTP.Router.Error.malformed) { try content.parse(&request) }
        #expect(request.content == bytes("xy"))
        request.content = bytes("x")
        #expect(try content.parse(&request) == bytes("x").first)
        #expect(request.content == nil)
        #expect(throws: HTTP.Router.Error.malformed) { try content.parse(&request) }
    }
}
