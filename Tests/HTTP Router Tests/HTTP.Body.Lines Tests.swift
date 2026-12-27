#if JSON
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Body.Lines Tests` {

        static let body = HTTP.Body.Lines(JSON.String())

        static func bytes(_ text: String) -> [Byte] {
            Array(text.utf8).map(Byte.init(bitPattern:))
        }

        @Test
        func `each value is written on a line of its own and read back`() throws {
            var bytes: [Byte] = []
            try Self.body.serialize(["a", "b\nc"], into: &bytes)
            #expect(bytes == Self.bytes("\"a\"\n\"b\\nc\"\n"))
            #expect(try Self.body.parse(&bytes) == ["a", "b\nc"])
            #expect(bytes.isEmpty)
        }

        @Test
        func `no values are written as no lines`() throws {
            var bytes: [Byte] = []
            try Self.body.serialize([], into: &bytes)
            #expect(bytes.isEmpty)
        }

        @Test
        func `empty lines and carriage returns are passed over, and a line of two values is refused`() throws {
            var bytes = Self.bytes("\"a\"\r\n\r\n\"b\"")
            #expect(try Self.body.parse(&bytes) == ["a", "b"])
            var two = Self.bytes("\"a\" \"b\"\n")
            #expect(throws: JSON.Error.self) { try Self.body.parse(&two) }
        }

        @Test
        func `a request carries the body as lines of JSON`() throws {
            let body = HTTP.Body.Coded(Self.body)
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            try body.serialize(["x"], into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/x-ndjson"])
            #expect(try body.parse(&request) == ["x"])
        }
    }
#endif
