#if Multipart
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IANA_Media_Types
    import Testing

    @Suite struct `HTTP.Body.Multipart.Related Tests` {}

    extension `HTTP.Body.Multipart.Related Tests` {
        static let related = HTTP.Body.Multipart.Related(
            root: .init(type: .json, content: [Byte](utf8: #"{"a":1}"#)),
            media: .init(type: .octetStream, content: [Byte](utf8: "x,y\r\n--related-boundary\r\n1,2\r\n"))
        )

        @Test
        func `two parts are written with their types and read back`() throws {
            var buffer: [Byte] = []
            let type = try HTTP.Body.Multipart.Relating().encode(Self.related, into: &buffer)
            let text = String(decoding: buffer.map(\.bitPattern), as: UTF8.self)
            #expect(type.description.hasPrefix("multipart/related; boundary=related-boundary-1"))
            #expect(text.hasPrefix("--related-boundary-1\r\nContent-Type: application/json\r\n\r\n{\"a\":1}\r\n"))
            #expect(text.hasSuffix("\r\n--related-boundary-1--\r\n"))
            #expect(try HTTP.Body.Multipart.Relating().decode(&buffer, as: type) == Self.related)
        }

        @Test
        func `the related body reads what it wrote, and reads nothing without a media type`() throws {
            var request = HTTP.Router.Request.blank

            try HTTP.Body.related.serialize(Self.related, into: &request)
            #expect(try HTTP.Body.related.parse(&request) == Self.related)

            var buffer: [Byte] = []
            try HTTP.Body.Multipart.Relating().serialize(Self.related, into: &buffer)
            #expect(!buffer.isEmpty)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try HTTP.Body.Multipart.Relating().parse(&buffer) }
        }
    }
#endif
