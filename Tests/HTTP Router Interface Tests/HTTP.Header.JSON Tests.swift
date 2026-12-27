#if Form && Interface && JSON
    import Byte
    import Coder_Macros
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IETF_RFC_3986
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Header.JSON Tests` {

        struct Headers: HTTP.Header.Record, Hashable {

            @Form
            struct Values: Hashable, Sendable {
                @Named("Dropbox-API-Arg")
                var argument: HTTP.Header.JSON<[String: String]>
                @Named("X-Request-Id")
                var id: String?
            }

            var values: Values

            var prefixed: [String: [String: String]] = [:]

            static var names: [String] { ["Dropbox-API-Arg", "X-Request-Id"] }

            static var lists: [String] { [] }

            static var prefixes: [String] { [] }
        }

        private let headers = Headers(values: .init(argument: .init(["path": "/é, \u{7F}\u{1F600}"]), id: "a"))

        private let text = #"{"path":"/\u00e9, \u007f\ud83d\ude00"}"#

        @Test
        func `a request header holds JSON in ASCII alone and reads back`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/upload"))
            let part = HTTP.Header.record(Headers.self)

            try part.serialize(headers, into: &request)

            #expect(request.headers.map { "\($0.name): \($0.value.text)" } == ["Dropbox-API-Arg: \(text)", "X-Request-Id: a"])
            #expect(try part.parse(&request) == headers)
        }

        @Test
        func `a reply gives its header read from JSON beside a body of bytes`() throws {
            let parts = HTTP.Reply.Parts(HTTP.Header.reply(Headers.self), HTTP.Reply.Octets())
            let message = HTTP.Reply.Message(status: .ok, headers: headers, body: [Byte](bitPatterns: [0x00, 0xFF]))
            var response = HTTP.Router.Response(status: .ok)

            try parts.serialize(message, into: &response)

            #expect(response.headers[.init(unchecked: "Dropbox-API-Arg")].first?.text == text)
            #expect(try parts.parse(&response) == message)
        }

        @Test(arguments: ["{", "[]", ""])
        func `a request header that is not the JSON of its type is refused by its name`(text: String) throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/upload"))
            request.headers.append(HTTP.Field(name: .init(unchecked: "Dropbox-API-Arg"), value: try HTTP.Field.Value(text)))

            let error = #expect(throws: HTTP.Router.Error.self) { try HTTP.Header.record(Headers.self).parse(&request) }

            guard case .refused(let refusal)? = error else {
                Issue.record("expected a refusal")
                return
            }
            #expect(refusal.place == .header("Dropbox-API-Arg"))
        }

        struct Mute: JSON.Coded, Hashable {

            static var coder: some JSON.Coding<Self> {
                JSON.String().map(to: { _ in Mute() }, from: { (_: Mute) throws(JSON.Error) -> String in throw .unknown })
            }
        }

        @Test
        func `a value its coder refuses is not written`() {
            var node = Form.Node.empty
            #expect(throws: Form.Error.invalid(path: [], value: "Mute", expected: "a value that JSON can state")) {
                try HTTP.Header.JSON<Mute>.fields.serialize(.init(Mute()), into: &node)
            }
            #expect(node == .empty)
        }
    }
#endif
