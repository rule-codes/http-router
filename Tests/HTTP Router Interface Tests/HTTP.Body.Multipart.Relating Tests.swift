#if Multipart && JSON
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import HTTP_Router_Multipart
    import IANA_Media_Types
    import JSON
    import Testing

    @Suite
    struct `HTTP.Body.Multipart.Relating Tests` {
        static let relating = HTTP.Body.Multipart.Relating(HTTP.Body.JSON(Swift.Double.coder))

        @Test
        func `a root part that the root's coder cannot read is malformed, and the body stays`() throws {
            let text = "--b7\r\nContent-Type: application/json\r\n\r\nnone\r\n--b7\r\nContent-Type: text/plain\r\n\r\nb\r\n--b7--\r\n"
            var content = [Byte](utf8: text)
            let type = try HTTP.MediaType("multipart/related; boundary=b7")

            #expect(throws: HTTP.Body.Multipart.Error.malformed) { try Self.relating.decode(&content, as: type) }
            #expect(content == [Byte](utf8: text))
        }

        @Test
        func `a root media type stated with a capital letter is read back`() throws {
            let relating = HTTP.Body.Multipart.Relating(
                HTTP.Body.JSON(Swift.Double.coder, type: "application", subtype: "vnd.shopOrder.v1+json")
            )
            var buffer: [Byte] = []

            let type = try relating.encode(.init(root: 1, media: .init(type: .octetStream, content: [])), into: &buffer)

            #expect(try relating.decode(&buffer, as: type).root == 1)
        }

        @Test
        func `a root that its coder cannot write is not written, and neither is the other part`() {
            var buffer: [Byte] = []

            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try Self.relating.encode(.init(root: .nan, media: .init(type: .octetStream, content: [])), into: &buffer)
            }
            #expect(buffer.isEmpty)
        }
    }
#endif
