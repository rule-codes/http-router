#if Arguments && Form && JSON && Multipart
    import Byte
    import Form
    import Form_Macros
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

    private struct Bare: HTTP.Header.Record {

        var values: String

        var prefixed: [String: [String: String]]

        static let names: [String] = []

        static let lists: [String] = []

        static let prefixes: [String] = []
    }
    private struct Tags: HTTP.Header.Record {
        @Form
        struct Values: Hashable, Sendable {
            var key: String?
        }

        var values: Values
        var prefixed: [String: [String: String]]

        static let names = ["key"]
        static let lists: [String] = []
        static let prefixes = ["X-Tag-"]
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

            #expect(try HTTP.Reply.Message.serialize(reply).serialize() == text)
            let read = try HTTP.Reply.Message<Labels, Answer>(jsonString: text)
            #expect(read.headers == labels && read.body == .ok(5) && read.status == .ok)
        }

        @Test
        func `a reply without headers and body is still an object`() throws {
            let reply = HTTP.Reply.Message(status: .noContent, headers: HTTP.Reply.Nothing(), body: Answer.empty)
            #expect(try HTTP.Reply.Message.serialize(reply).serialize() == #"{"status":204,"headers":{},"body":{"empty":null}}"#)
        }

        @Test
        func `an upload reads without its files, and is refused where it needs one`() throws {
            let coder = HTTP.Body.Multipart.Arguments<Letter>()
            #expect(try coder.parse(json: .object([("to", .string("a"))])) == Letter(values: ["to": "a"], files: [:]))
            #expect(throws: JSON.Error.self) { try coder.parse(json: .object([("secret", .string("a"))])) }
        }

        @Test
        func `the arguments of an upload are its fields, written without files`() throws {
            let coder = HTTP.Body.Multipart.Arguments<Letter>()
            var trail = JSON.Shape.Trail()

            #expect(coder.shape(in: &trail) == coder.shape)
            #expect(try coder.parse(#"{"to":"a"}"#) == Letter(values: ["to": "a"], files: [:]))
            var written: [UInt8] = []
            try coder.serialize(try #require(Letter(values: ["to": "a"], files: [:])), into: &written)
            #expect(String(decoding: written, as: UTF8.self) == #"{"to":"a"}"#)
        }

        @Test
        func `the arguments of header fields name each prefix, in order`() throws {
            let coder = HTTP.Header.Arguments<Labels>()
            let labels = Labels(values: [:], prefixed: ["X-Label-": ["a": "1"], "X-Extra-": ["b": "2"]])
            var written: [UInt8] = []

            try coder.serialize(labels, into: &written)

            #expect(String(decoding: written, as: UTF8.self) == #"{"X-Extra-":{"b":"2"},"X-Label-":{"a":"1"}}"#)
            guard case .object(let members) = HTTP.Header.Arguments<Tags>().shape.unnamed else {
                Issue.record("not an object")
                return
            }
            #expect(members.map(\.key) == ["key", "X-Tag-"])
        }

        @Test
        func `no reply headers are an empty object`() throws {
            #expect(HTTP.Reply.Nothing.coder.shape == .object([]))
            _ = try HTTP.Reply.Nothing.coder.parse("{}")
        }

        @Test
        func `an upload that holds a file is not written as arguments`() throws {
            let letter = try #require(Letter(values: ["to": "a"], files: ["key": [.init(name: "a.txt", content: [])]]))
            var written: [UInt8] = []
            #expect(throws: JSON.Error.typeMismatch(expected: "a value without files", got: "Letter")) {
                try HTTP.Body.Multipart.Arguments<Letter>().serialize(letter, into: &written)
            }
            #expect(written.isEmpty)
        }

        @Test
        func `the arguments of header fields read their fields and each prefix, and are one object`() throws {
            let coder = HTTP.Header.Arguments<Labels>()
            let read = try coder.parse(#"{"Idempotency-Key":"k","X-Label-":{"a":"1"}}"#)
            #expect(read == Labels(values: ["Idempotency-Key": "k"], prefixed: ["X-Label-": ["a": "1"]]))
            #expect(try coder.parse(#"{"Idempotency-Key":"k"}"#) == Labels(values: ["Idempotency-Key": "k"], prefixed: [:]))
            #expect(throws: JSON.Error.self) { try coder.parse("[1]") }
            #expect(coder.shape == .any)
        }

        @Test
        func `a prefix without fields is not written`() throws {
            var written: [UInt8] = []
            try HTTP.Header.Arguments<Labels>().serialize(Labels(values: [:], prefixed: ["X-Label-": [:]]), into: &written)
            #expect(String(decoding: written, as: UTF8.self) == "{}")
        }

        @Test(arguments: ["5", "{}", #"{"other":1}"#, #"{"ok":1,"empty":null}"#])
        func `a value that is not one object under the name of one case is refused`(text: String) {
            #expect(throws: JSON.Error.typeMismatch(expected: "Answer under the name of its case", got: text)) {
                try Answer.coder.parse(text)
            }
        }

        @Test
        func `header fields that are one text and no object are not written`() {
            var written: [UInt8] = []
            #expect(throws: JSON.Error.typeMismatch(expected: "an object", got: #""a""#)) {
                try HTTP.Header.Arguments<Bare>().serialize(Bare(values: "a", prefixed: [:]), into: &written)
            }
            #expect(written.isEmpty)
        }
    }
#endif
