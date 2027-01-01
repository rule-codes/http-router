#if JSON
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Body.JSON.Marked Tests` {

        static let body = HTTP.Body.json([String: String].self, marking: "kind", as: "note")

        static func request(_ text: String) -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            request.content = bytes(text)
            return request
        }

        @Test
        func `the mark is written last, once, in the object of the value`() throws {
            var request = Self.request("")
            try Self.body.serialize(["a": "b", "kind": "other"], into: &request)
            #expect(request.content == bytes(#"{"a":"b","kind":"note"}"#))
            #expect(try Self.body.parse(&request) == ["a": "b"])
        }

        @Test
        func `an object without the mark is read, and one with another mark is refused`() throws {
            var unmarked = Self.request(#"{"a":"b"}"#)
            #expect(try Self.body.parse(&unmarked) == ["a": "b"])
            let coder = HTTP.Body.JSON<[String: String].Codec>.Marked([String: String].coder, marking: "kind", as: "note")
            #expect(throws: JSON.Error.typeMismatch(expected: #"kind: "note""#, got: #""bill""#)) {
                try coder.parse(#"{"a":"b","kind":"bill"}"#)
            }
        }

        @Test
        func `a value that is no object is read as it is, and is not written, for it can hold no mark`() throws {
            let coder = HTTP.Body.JSON<String.Codec>.Marked(String.coder, marking: "kind", as: "note")
            #expect(try coder.parse(#""a""#) == "a")
            var written: HTTP.Body.JSON<String.Codec>.Marked.Buffer = []
            #expect(throws: JSON.Error.typeMismatch(expected: "an object", got: "another value")) {
                try coder.serialize("a", into: &written)
            }
            #expect(written.isEmpty)
        }
    }
#endif
