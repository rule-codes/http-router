#if Multipart
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IETF_RFC_7578
    import IETF_RFC_9110
    import Testing

    extension HTTP.Body.Multipart {
        @Suite
        struct Test {
            @Suite
            struct Unit {}
        }
    }

    extension HTTP.Body.Multipart.Test.Unit {
        @Test
        func `fields are written as form data with a fixed boundary and read back`() throws {
            let form = IETF.RFC.`7578`.Form.Data.Decoded(
                fields: [
                    try .init(name: "metadata", value: #"{"episode":"1"}"#),
                    try .init(name: "url", value: "https://example.com/a.png"),
                ],
                files: []
            )
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/images"))

            try HTTP.Body.multipart.serialize(form, into: &request)

            #expect(request.headers[.contentType].first?.text == "multipart/form-data; boundary=form-data-boundary")
            #expect(
                String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
                    == "--form-data-boundary\r\n"
                    + #"Content-Disposition: form-data; name="metadata""# + "\r\nContent-Type: text/plain; charset=UTF-8\r\n\r\n"
                    + #"{"episode":"1"}"# + "\r\n"
                    + "--form-data-boundary\r\n"
                    + #"Content-Disposition: form-data; name="url""# + "\r\nContent-Type: text/plain; charset=UTF-8\r\n\r\n"
                    + "https://example.com/a.png\r\n"
                    + "--form-data-boundary--\r\n"
            )
            #expect(try HTTP.Body.multipart.parse(&request) == form)
        }

        @Test
        func `a body with a file is read with the boundary its content type declares`() throws {
            let text =
                "--b7\r\nContent-Disposition: form-data; name=\"id\"\r\n\r\nlogo\r\n"
                + "--b7\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.png\"\r\nContent-Type: image/png\r\n\r\nPNG\r\n"
                + "--b7--\r\n"
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/images"))
            request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "multipart/form-data; boundary=b7")))
            request.content = text.utf8.map(Byte.init(bitPattern:))

            let form = try HTTP.Body.multipart.parse(&request)

            #expect(form["id"] == "logo")
            #expect(form.file(named: "file")?.content == Array("PNG".utf8))
        }

        @Test
        func `form data is written as bytes and not read without the content type that names its boundary`() throws {
            var content: [Byte] = []
            try HTTP.Body.Multipart().serialize(.init(fields: [try .init(name: "id", value: "logo")], files: []), into: &content)

            #expect(!content.isEmpty)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try HTTP.Body.Multipart().parse(&content) }
        }

        @Test
        func `a body without a boundary does not read`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/images"))
            request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "multipart/form-data")))
            request.content = Array("x".utf8).map(Byte.init(bitPattern:))

            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Body.multipart.parse(&request) }
        }
    }
#endif
