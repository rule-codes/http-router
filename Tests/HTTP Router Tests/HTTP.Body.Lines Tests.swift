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

        @Test
        func `a record type gives a body of lines, of its own media type when stated`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            let lines = HTTP.Body.lines(String.self)
            try lines.serialize(["x"], into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/x-ndjson"])
            #expect(try lines.parse(&request) == ["x"])

            var stated = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            let jsonl = HTTP.Body.lines(String.self, type: "application", subtype: "jsonl")
            try jsonl.serialize(["y"], into: &stated)
            #expect(stated.headers[.contentType].map(\.text) == ["application/jsonl"])
            #expect(try jsonl.parse(&stated) == ["y"])
        }

        @Test
        func `lines are written after what stands there, and none when one value is refused`() throws {
            var written = Self.bytes("[]\n")
            try Self.body.serialize(["a", "b"], into: &written)
            #expect(written == Self.bytes("[]\n\"a\"\n\"b\"\n"))

            let short = JSON.String().map(
                to: { $0 },
                from: { (text: String) throws(JSON.Error) -> String in
                    guard text.count < 2 else { throw .unknown }
                    return text
                }
            )
            var kept = Self.bytes("[]\n")
            #expect(throws: JSON.Error.unknown) { try HTTP.Body.Lines(short).serialize(["a", "long"], into: &kept) }
            #expect(kept == Self.bytes("[]\n"))
        }
    }
#endif
