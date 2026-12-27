#if Multipart
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IANA_Media_Types
    import Testing

    @Suite struct `HTTP.Body.Multipart.Related Tests` {}

    extension `HTTP.Body.Multipart.Related Tests` {
        static let relating = HTTP.Body.Multipart.Relating(HTTP.Body.Octets(as: .json))

        static let related = HTTP.Body.Multipart.Related(
            root: [Byte](utf8: #"{"a":1}"#),
            media: .init(type: .octetStream, content: [Byte](utf8: "x,y\r\n--related-boundary\r\n1,2\r\n"))
        )

        @Test
        func `two parts are written with their types and read back`() throws {
            var buffer: [Byte] = []
            let type = try Self.relating.encode(Self.related, into: &buffer)
            let text = String(decoding: buffer.map(\.bitPattern), as: UTF8.self)
            #expect(type.description.hasPrefix("multipart/related; boundary=related-boundary-1"))
            #expect(text.hasPrefix("--related-boundary-1\r\nContent-Type: application/json\r\n\r\n{\"a\":1}\r\n"))
            #expect(text.hasSuffix("\r\n--related-boundary-1--\r\n"))
            #expect(try Self.relating.decode(&buffer, as: type) == Self.related)
        }

        @Test
        func `the related body reads what it wrote, and reads nothing without a media type`() throws {
            var request = HTTP.Router.Request.blank

            try HTTP.Body.related(HTTP.Body.Octets(as: .json)).serialize(Self.related, into: &request)
            #expect(try HTTP.Body.related(HTTP.Body.Octets(as: .json)).parse(&request) == Self.related)

            var buffer: [Byte] = []
            try Self.relating.serialize(Self.related, into: &buffer)
            #expect(!buffer.isEmpty)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try Self.relating.parse(&buffer) }
        }

        @Test(arguments: ["multipart/related", "multipart/related; boundary=\"a \""])
        func `a media type without a boundary that can be one is refused as such`(type: String) throws {
            var content = [Byte](utf8: "--a--\r\n")
            let type = try HTTP.MediaType(type)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try Self.relating.decode(&content, as: type) }
        }

        @Test(arguments: [
            "--b7\r\nContent-Type: text/plain\r\n\r\na\r\n",
            "--b7\r\nContent-Type: text/plain\r\n\r\na\r\n--b7--\r\n",
            "--b7\r\nContent-Type: text/plain\r\n\r\na\r\n--b7\r\n\r\nb\r\n--b7--\r\n",
        ])
        func `a body that never closes, has one part or a part without a type is malformed and stays`(text: String) throws {
            var content = [Byte](utf8: text)
            let type = try HTTP.MediaType("multipart/related; boundary=b7")
            #expect(throws: HTTP.Body.Multipart.Error.malformed) { try Self.relating.decode(&content, as: type) }
            #expect(content == [Byte](utf8: text))
        }

        @Test
        func `a media type that would begin another header line is not written, and neither is the part before it`() {
            let type = HTTP.MediaType(type: .init(__unchecked: (), rawValue: "text"), subtype: .init(__unchecked: (), rawValue: "a\r\nb"))
            var buffer: [Byte] = []
            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try Self.relating.encode(.init(root: Self.related.root, media: .init(type: type, content: [])), into: &buffer)
            }
            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try HTTP.Body.Multipart.Relating(HTTP.Body.Octets(as: type)).encode(Self.related, into: &buffer)
            }
            #expect(buffer.isEmpty)
        }

        @Test
        func `a root part of another media type than the root's coder is malformed`() throws {
            var content = [Byte](utf8: "--b7\r\nContent-Type: text/plain\r\n\r\na\r\n--b7\r\nContent-Type: text/plain\r\n\r\nb\r\n--b7--\r\n")
            let type = try HTTP.MediaType("multipart/related; boundary=b7")
            #expect(throws: HTTP.Body.Multipart.Error.malformed) { try Self.relating.decode(&content, as: type) }
        }

        @Test
        func `content that holds every boundary is not written, in whichever part it stands`() throws {
            let holding = [Byte](utf8: "--related-boundary")
            let other = [Byte](utf8: "{}")
            for related in [
                HTTP.Body.Multipart.Related(root: holding, media: .init(type: .octetStream, content: other)),
                .init(root: other, media: .init(type: .octetStream, content: holding)),
            ] {
                var buffer: [Byte] = []
                #expect(try Self.relating.encode(related, into: &buffer).description.hasSuffix("related-boundary-1"))
            }
            let all = (["--related-boundary"] + (1...16).map { "--related-boundary-\($0)" }).joined(separator: "\r\n")
            var buffer: [Byte] = []
            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try Self.relating.encode(.init(root: other, media: .init(type: .octetStream, content: [Byte](utf8: all))), into: &buffer)
            }
            #expect(buffer.isEmpty)
        }
    }
#endif
