#if JSON
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import IANA_Media_Types
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Body.JSON Tests` {

        static let body = HTTP.Body.JSON(JSON.Array(JSON.String()))

        @Test
        func `a value is written as JSON text and read back`() throws {
            var bytes: [Byte] = []
            #expect(try Self.body.encode(["a", "é"], into: &bytes) == HTTP.MediaType.json)
            #expect(bytes == Array(#"["a","é"]"#.utf8).map(Byte.init(bitPattern:)))
            #expect(try Self.body.parse(&bytes) == ["a", "é"])
            #expect(bytes.isEmpty)
        }

        @Test
        func `text that is not the coder's JSON is refused and stays`() {
            for text in ["", "[1]", #"["a"] x"#, #"{"a":1}"#] {
                var bytes = Array(text.utf8).map(Byte.init(bitPattern:))
                #expect(throws: JSON.Error.self) { try Self.body.parse(&bytes) }
                #expect(bytes.count == text.utf8.count)
            }
        }

        @Test
        func `a request carries the body with its content type and routes back`() throws {
            let body = HTTP.Body.Coded(Self.body)
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            try body.serialize(["x"], into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/json"])
            #expect(try body.parse(&request) == ["x"])
        }

        @Test
        func `a body of a media type of its own is sent as that type and refuses another`() throws {
            let body = HTTP.Body.Coded(HTTP.Body.JSON(JSON.String(), type: "application", subtype: "x-amz-json-1.0"))
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            try body.serialize("x", into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/x-amz-json-1.0"])
            var plain = request
            #expect(try body.parse(&request) == "x")
            plain.headers.remove(.contentType)
            plain.headers.append(try HTTP.Field(contentType: .json))
            #expect(throws: HTTP.Router.Error.mismatch) { try body.parse(&plain) }
        }

        @Test
        func `a media type stated with a capital letter is read back`() throws {
            let body = HTTP.Body.json([String: String].self, type: "application", subtype: "vnd.shopOrder.v1+json")
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))

            try body.serialize(["a": "b"], into: &request)

            #expect(request.headers[.contentType].map(\.text) == ["application/vnd.shopOrder.v1+json"])
            #expect(try body.parse(&request) == ["a": "b"])
        }

        @Test
        func `a record type gives a body of a stated media type, marked or not`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            let plain = HTTP.Body.json([String: String].self, type: "application", subtype: "ld+json")

            try plain.serialize(["a": "b"], into: &request)

            #expect(request.headers[.contentType].map(\.text) == ["application/ld+json"])
            #expect(try plain.parse(&request) == ["a": "b"])

            let marked = HTTP.Body.json([String: String].self, type: "application", subtype: "ld+json", marking: "kind", as: "note")
            var second = HTTP.Router.Request(method: .post, target: try HTTP.Target("/"))
            try marked.serialize(["a": "b"], into: &second)

            #expect(second.headers[.contentType].map(\.text) == ["application/ld+json"])
            #expect(try marked.parse(&second) == ["a": "b"])
        }
    }
#endif
