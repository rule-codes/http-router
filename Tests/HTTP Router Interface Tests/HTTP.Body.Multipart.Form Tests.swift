#if Multipart && Form
    import Byte
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Body.Multipart.Form Tests` {

        static let message = Form.Record(
            Form.Member("to", Form.Repeated(Form.Scalar<String>())),
            Form.Member("subject", Form.Scalar<String>())
        )

        @Test
        func `a form value is written as form data, a field for each pair, and read back`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/messages"))
            let body = HTTP.Body.Coded(HTTP.Body.Multipart.Form(Self.message))

            try body.serialize((["a@example.com", "b@example.com"], "Hi"), into: &request)

            #expect(request.headers[.contentType].first?.text == "multipart/form-data; boundary=form-data-boundary")
            let text = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
            #expect(text.split(separator: #"name="to""#).count == 3)
            let read = try body.parse(&request)
            #expect(read.0 == ["a@example.com", "b@example.com"])
            #expect(read.1 == "Hi")
        }

        @Form
        struct Note: Hashable, Sendable {
            var subject: String
        }

        @Test
        func `a form coded type is a form data body that reads back`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/notes"))
            let body = HTTP.Body.multipart(Note.self)

            try body.serialize(Note(subject: "Hi"), into: &request)

            #expect(try body.parse(&request) == Note(subject: "Hi"))
        }

        @Test
        func `a form value is not read without the content type that names its boundary`() throws {
            var content: [Byte] = []
            try HTTP.Body.Multipart.Form(Self.message).serialize((["a@example.com"], "Hi"), into: &content)

            #expect(!content.isEmpty)
            #expect(throws: HTTP.Body.Multipart.Error.boundary) { try HTTP.Body.Multipart.Form(Self.message).parse(&content) }
        }
    }
#endif
