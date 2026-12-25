#if Form
    import Byte
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Body.Marked Tests` {

        private func body(_ action: String) -> HTTP.Body.Marked<Form.Record<Form.Scalar<String>>> {
            .init(Form.Record(Form.Member("RoleName", String.fields)), in: .dotted, marks: ["Version": "2011-06-15", "Action": action])
        }

        @Test
        func `A marked form writes its marks before its fields`() throws {
            var request = HTTP.Router.Request.blank
            try body("AssumeRole").serialize("a b", into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/x-www-form-urlencoded"])
            let text = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
            #expect(text == "Action=AssumeRole&Version=2011-06-15&RoleName=a+b")
        }

        @Test
        func `Another mark is a mismatch and leaves the request whole`() throws {
            var request = HTTP.Router.Request.blank
            try body("AssumeRole").serialize("a", into: &request)
            #expect(throws: HTTP.Router.Error.mismatch) { try body("GetCallerIdentity").parse(&request) }
            #expect(try body("AssumeRole").parse(&request) == "a")
        }
    }
#endif
