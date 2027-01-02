#if Multipart && Form
    import Byte
    import Form
    import Foundation
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import HTTP_Router_Test_Support
    import IANA_Media_Types
    import IETF_RFC_7578
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Body.Multipart.Uploading Tests` {

        @Test
        func `an upload is rebuilt from its values and files`() {
            let file = HTTP.Body.Multipart.File(name: "a.txt", content: [])
            #expect(HTTP.Router.Laws.rebuilds(Upload(file: file, purpose: "p")))
        }

        @Form
        struct Values: Hashable, Sendable {
            var purpose: String
        }

        struct Upload: HTTP.Body.Multipart.Upload, Hashable {

            var file: HTTP.Body.Multipart.File

            var purpose: String

            init(file: HTTP.Body.Multipart.File, purpose: String) {
                self.file = file
                self.purpose = purpose
            }

            init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
                guard let file = files["file"]?.first else { return nil }
                self.init(file: file, purpose: values.purpose)
            }

            var values: Values { .init(purpose: purpose) }

            var files: [String: [HTTP.Body.Multipart.File]] { ["file": [file]] }
        }

        static func bytes(_ text: String) -> [Byte] { [Byte](utf8: text) }

        @Test
        func `an upload is written as a part for each field and file and read back`() throws {
            let upload = Upload(
                file: .init(name: "a.png", type: .octetStream, content: [Byte](bitPatterns: [0, 13, 10, 255])),
                purpose: "dispute_evidence"
            )
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))

            try HTTP.Body.multipart(Upload.self).serialize(upload, into: &request)

            let content = String(decoding: request.content ?? [], as: UTF8.self)
            #expect(content.contains(#"name="purpose""#))
            #expect(content.contains(#"filename="a.png""#))
            #expect(content.contains("Content-Type: application/octet-stream"))
            #expect(try HTTP.Body.multipart(Upload.self).parse(&request) == upload)
        }

        @Test
        func `an upload keeps a file without a file name`() throws {
            let upload = Upload(
                file: .init(type: .zip, content: [Byte](bitPatterns: [0, 255])),
                purpose: "publication"
            )
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))

            try HTTP.Body.multipart(Upload.self).serialize(upload, into: &request)

            #expect(!String(decoding: request.content ?? [], as: UTF8.self).contains("filename="))
            #expect(try HTTP.Body.multipart(Upload.self).parse(&request) == upload)
        }

        struct Uploads: HTTP.Body.Multipart.Upload, Hashable {

            var attached: [HTTP.Body.Multipart.File]

            init(attached: [HTTP.Body.Multipart.File]) {
                self.attached = attached
            }

            init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
                self.init(attached: files["attachment"] ?? [])
            }

            var values: Values { .init(purpose: "mail") }

            var files: [String: [HTTP.Body.Multipart.File]] { ["attachment": attached] }
        }

        struct Typed: HTTP.Body.Multipart.Upload, Hashable {

            var purpose: String

            init(purpose: String) {
                self.purpose = purpose
            }

            init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
                self.init(purpose: values.purpose)
            }

            var values: Values { .init(purpose: purpose) }

            var files: [String: [HTTP.Body.Multipart.File]] { [:] }

            static var contentTypes: [String: String] { ["purpose": "application/json"] }
        }

        @Test
        func `a field with a stated content type is written with it and read back`() throws {
            let upload = Typed(purpose: #"{"a":1}"#)
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))

            try HTTP.Body.multipart(Typed.self).serialize(upload, into: &request)

            let content = String(decoding: request.content ?? [], as: UTF8.self)
            #expect(content.contains("Content-Type: application/json"))
            #expect(!content.contains("text/plain"))
            #expect(try HTTP.Body.multipart(Typed.self).parse(&request) == upload)
        }

        @Test
        func `several files of one field are written as one part each and read back in order`() throws {
            let upload = Uploads(attached: [
                .init(name: "a.txt", content: Self.bytes("first")),
                .init(name: "b.txt", content: Self.bytes("second")),
            ])
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))

            try HTTP.Body.multipart(Uploads.self).serialize(upload, into: &request)

            #expect(try HTTP.Body.multipart(Uploads.self).parse(&request) == upload)
        }

        @Test
        func `an upload without its file does not read`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))
            request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "multipart/form-data; boundary=b7")))
            request.content = Self.bytes("--b7\r\nContent-Disposition: form-data; name=\"purpose\"\r\n\r\nx\r\n--b7--\r\n")

            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Body.multipart(Upload.self).parse(&request) }
        }

        struct Pair: HTTP.Body.Multipart.Upload, Hashable {

            var front: HTTP.Body.Multipart.File

            var back: HTTP.Body.Multipart.File

            init(front: HTTP.Body.Multipart.File, back: HTTP.Body.Multipart.File) {
                self.front = front
                self.back = back
            }

            init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
                guard let front = files["front"]?.first, let back = files["back"]?.first else { return nil }
                self.init(front: front, back: back)
            }

            var values: Values { .init(purpose: "identity") }

            var files: [String: [HTTP.Body.Multipart.File]] { ["front": [front], "back": [back]] }
        }

        @Test
        func `files of several fields are written by field name, and nothing is read without a media type`() throws {
            let pair = Pair(
                front: .init(name: "f.txt", content: Self.bytes("front")),
                back: .init(name: "b.txt", content: Self.bytes("back"))
            )
            let coder = HTTP.Body.Multipart.Uploading<Pair>()
            var buffer: [Byte] = []

            try coder.serialize(pair, into: &buffer)

            let content = String(decoding: buffer, as: UTF8.self)
            let back = try #require(content.range(of: #"filename="b.txt""#))
            let front = try #require(content.range(of: #"filename="f.txt""#))
            #expect(back.lowerBound < front.lowerBound)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try coder.parse(&buffer) }
        }

        @Test
        func `a marked upload carries its mark, and is read with it or without it but not with another`() throws {
            let body = HTTP.Body.multipart(Typed.self, marking: "kind", as: "note")
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))
            try body.serialize(Typed(purpose: "a"), into: &request)
            let type = try #require(request.headers[.contentType].first?.text)
            let content = try #require(request.content)
            var read = content
            let written = try HTTP.Body.Multipart().decode(&read, as: try HTTP.MediaType(type))
            #expect(written.fields.map(\.name) == ["purpose", "kind"])
            #expect(written["kind"] == "note")
            #expect(try body.parse(&request) == Typed(purpose: "a"))

            var unmarked = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))
            try HTTP.Body.multipart(Typed.self).serialize(Typed(purpose: "a"), into: &unmarked)
            #expect(try body.parse(&unmarked) == Typed(purpose: "a"))

            request.content = content
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Body.multipart(Typed.self, marking: "kind", as: "bill").parse(&request)
            }
        }

        @Test
        func `a mark is taken out before the fields are read`() throws {
            let coder = HTTP.Body.Multipart.Uploading<Loose>(marking: .init("kind", "note"))
            var content: [Byte] = []
            let type = try coder.encode(Loose(values: ["a": "b"]), into: &content)
            #expect(try coder.decode(&content, as: type) == Loose(values: ["a": "b"]))
        }

        struct Loose: HTTP.Body.Multipart.Upload, Hashable {

            var values: [String: String]

            var files: [String: [HTTP.Body.Multipart.File]] { [:] }

            init(values: [String: String]) {
                self.values = values
            }

            init?(values: [String: String], files: [String: [HTTP.Body.Multipart.File]]) {
                self.init(values: values)
            }
        }

        @Test
        func `an upload without a field its form needs is malformed`() throws {
            var content = Self.bytes("--b7\r\nContent-Disposition: form-data; name=\"other\"\r\n\r\na\r\n--b7--\r\n")
            let type = try HTTP.MediaType("multipart/form-data; boundary=b7")
            #expect(throws: HTTP.Body.Multipart.Error.malformed) {
                try HTTP.Body.Multipart.Uploading<Typed>().decode(&content, as: type)
            }
        }

        @Test
        func `a file without a name is not written`() {
            var content: [Byte] = []
            #expect(throws: HTTP.Body.Multipart.Error.unprintable) {
                try HTTP.Body.Multipart.Uploading<Uploads>().encode(Uploads(attached: [.init(name: "", content: [])]), into: &content)
            }
            #expect(content.isEmpty)
        }
    }
#endif
