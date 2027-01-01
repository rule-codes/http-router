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
        func `a binary part without a file name is read and written back unchanged`() throws {
            var content = [Byte](
                utf8: "--form-data-boundary\r\nContent-Disposition: form-data; name=\"source-archive\"\r\n"
                    + "Content-Type: application/zip\r\n\r\n"
            )
            content += [0x50, 0x4B, 0xFF, 0x00].map { Byte(bitPattern: $0) }
            content += [Byte](utf8: "\r\n--form-data-boundary--\r\n")
            let type = try HTTP.MediaType("multipart/form-data; boundary=form-data-boundary")
            var input = content

            let form = try HTTP.Body.Multipart().decode(&input, as: type)

            #expect(form.file(named: "source-archive")?.filename == nil)
            #expect(form.file(named: "source-archive")?.content == [0x50, 0x4B, 0xFF, 0x00])
            var written: [Byte] = []
            _ = try HTTP.Body.Multipart().encode(form, into: &written)
            #expect(written == content)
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

        @Test(arguments: ["multipart/form-data", "multipart/form-data; boundary=\"a \""])
        func `a media type without a boundary that can be one is refused as such`(type: String) throws {
            var content: [Byte] = [Byte](utf8: "--a--\r\n")
            let type = try HTTP.MediaType(type)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try HTTP.Body.Multipart().decode(&content, as: type) }
        }

        @Test(arguments: ["--b7\r\nContent-Disposition: form-data; name=\"id\"\r\n\r\nlogo\r\n", "--b7\r\n\r\nlogo\r\n--b7--\r\n"])
        func `a body that never closes, or a part without a name, is malformed and stays`(text: String) throws {
            var content = [Byte](utf8: text)
            let type = try HTTP.MediaType("multipart/form-data; boundary=b7")
            #expect(throws: HTTP.Body.Multipart.Error.malformed) { try HTTP.Body.Multipart().decode(&content, as: type) }
            #expect(content == [Byte](utf8: text))
        }

        @Test
        func `a value that holds the boundary is written between others, and one that holds them all is not`() throws {
            let holding = IETF.RFC.`7578`.Form.Data.Decoded(
                fields: [try .init(name: "note", value: "a\r\n--form-data-boundary\r\nb")],
                files: []
            )
            var content: [Byte] = []
            let type = try HTTP.Body.Multipart().encode(holding, into: &content)
            #expect(type.description == "multipart/form-data; boundary=form-data-boundary-1")
            #expect(try HTTP.Body.Multipart().decode(&content, as: type) == holding)

            let all = (["--form-data-boundary"] + (1...16).map { "--form-data-boundary-\($0)" }).joined(separator: "\r\n")
            var none: [Byte] = []
            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try HTTP.Body.Multipart().encode(.init(fields: [try .init(name: "note", value: all)], files: []), into: &none)
            }
            #expect(none.isEmpty)
        }
    }
#endif
