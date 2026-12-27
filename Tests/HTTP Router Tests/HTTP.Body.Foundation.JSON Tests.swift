#if Foundation
    import HTTP
    import HTTP_Router
    import HTTP_Router_Foundation_Integration
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Body.Foundation.JSON Tests` {

        static let body = HTTP.Body.Coded(HTTP.Body.Foundation.JSON([Double].self))

        @Test
        func `a value is written as JSON text and read back`() throws {
            var request = try posting()
            try Self.body.serialize([1.5], into: &request)
            #expect(request.headers.map(\.description) == ["Content-Type: application/json"])
            #expect(request.content == bytes("[1.5]"))
            #expect(try Self.body.parse(&request) == [1.5])
        }

        @Test
        func `a number that JSON has no text for is not written`() throws {
            var request = try posting()
            #expect(throws: HTTP.Router.Error.unprintable) { try Self.body.serialize([.infinity], into: &request) }
            #expect(request.content == nil)
        }

        @Test
        func `text of another shape is malformed and stays`() throws {
            var request = try posting(content: #"{"a":1}"#)
            #expect(throws: HTTP.Router.Error.malformed) { try Self.body.parse(&request) }
            #expect(request.content == bytes(#"{"a":1}"#))
        }
    }
#endif
