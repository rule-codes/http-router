#if Multipart && Form
    import Byte
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IANA_Media_Types
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Body.Multipart.Uploading Tests` {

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

        static func bytes(_ text: String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }

        @Test
        func `an upload is written as a part for each field and file and read back`() throws {
            let upload = Upload(
                file: .init(name: "a.png", type: .octetStream, content: [0, 13, 10, 255].map { Byte(bitPattern: $0) }),
                purpose: "dispute_evidence"
            )
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/files"))

            try HTTP.Body.multipart(Upload.self).serialize(upload, into: &request)

            let content = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
            #expect(content.contains(#"name="purpose""#))
            #expect(content.contains(#"filename="a.png""#))
            #expect(content.contains("Content-Type: application/octet-stream"))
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

            let content = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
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
    }
#endif
