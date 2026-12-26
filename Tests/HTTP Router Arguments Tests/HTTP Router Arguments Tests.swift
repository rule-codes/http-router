#if Arguments && Form && JSON && Multipart
    import Byte
    import Form
    import HTTP
    import HTTP_Router_Arguments
    import HTTP_Router_Form
    import HTTP_Router_Multipart
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP Router Arguments Tests` {
        @Suite
        struct Unit {}
    }

    private struct Labels: HTTP.Header.Record, JSON.Coded, Equatable {
        var values: [String: String]
        var prefixed: [String: [String: String]]

        static let names = ["Idempotency-Key"]
        static let lists: [String] = []
        static let prefixes = ["X-Label-"]
        static var coder: HTTP.Header.Arguments<Self> { .init() }

        init(values: [String: String], prefixed: [String: [String: String]]) {
            self.values = values.filter { Self.names.contains($0.key) }
            self.prefixed = prefixed
        }
    }

    private struct Letter: HTTP.Body.Multipart.Upload, Equatable {
        var values: [String: String]
        var files: [String: [HTTP.Body.Multipart.File]]

        init?(values: [String: String], files: [String: [HTTP.Body.Multipart.File]]) {
            guard values["secret"] == nil || files["key"] != nil else { return nil }
            self.values = values
            self.files = files
        }
    }

    private enum Answer: JSON.Coded, Equatable {
        case ok(Int)
        case empty

        static var coder: HTTP.Reply.Named<Self> {
            .init(
                reading: { (name: String, json: JSON) throws(JSON.Error) in
                    switch name {
                    case "ok": .ok(try Int.coder.parse(json: json))
                    case "empty": .empty
                    default: nil
                    }
                },
                writing: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .ok(let value): ("ok", try Int.coder.json(value))
                    case .empty: ("empty", .null)
                    }
                }
            )
        }
    }

    extension `HTTP Router Arguments Tests`.Unit {
        @Test
        func `a reply with headers is one object of its status, its headers and its body`() throws {
            let labels = Labels(values: ["Idempotency-Key": "k"], prefixed: ["X-Label-": ["color": "red"]])
            let reply = HTTP.Reply.Message(status: .ok, headers: labels, body: Answer.ok(5))
            let text = #"{"status":200,"headers":{"Idempotency-Key":"k","X-Label-":{"color":"red"}},"body":{"ok":5}}"#

            #expect(HTTP.Reply.Message.serialize(reply).serialize() == text)
            let read = try HTTP.Reply.Message<Labels, Answer>(jsonString: text)
            #expect(read.headers == labels && read.body == .ok(5) && read.status == .ok)
        }

        @Test
        func `a reply without headers and body is still an object`() {
            let reply = HTTP.Reply.Message(status: .noContent, headers: HTTP.Reply.Nothing(), body: Answer.empty)
            #expect(HTTP.Reply.Message.serialize(reply).serialize() == #"{"status":204,"headers":{},"body":{"empty":null}}"#)
        }

        @Test
        func `an upload reads without its files, and is refused where it needs one`() throws {
            let coder = HTTP.Body.Multipart.Arguments<Letter>()
            #expect(try coder.parse(json: .object([("to", .string("a"))])) == Letter(values: ["to": "a"], files: [:]))
            #expect(throws: JSON.Error.self) { try coder.parse(json: .object([("secret", .string("a"))])) }
        }

        @Test
        func `an unshaped coder reads the same value and tells no shape`() throws {
            #expect(JSON.Unshaped(Int.coder).shape == .any)
            #expect(try JSON.Unshaped(Int.coder).parse("5") == 5)
        }
    }
#endif
