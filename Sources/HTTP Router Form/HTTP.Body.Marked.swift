#if Form
    import Byte
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Body {

        public struct Marked<Value: Form::Form.Coding> {

            public let coder: Value

            public let notation: Form::Form.Notation

            public let marks: [Swift.String: Swift.String]

            public init(_ coder: Value, in notation: Form::Form.Notation = .bracketed, marks: [Swift.String: Swift.String]) {
                self.coder = coder
                self.notation = notation
                self.marks = marks
            }
        }
    }

    extension HTTP.Body.Marked: Sendable where Value: Sendable {}

    extension HTTP.Body.Marked: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Value.Output

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value.Output {
            var rest = input
            let bytes = try Self.bytes.parse(&rest)
            var node: Form::Form.Node
            do throws(Form::Form.Error) {
                node = try Form::Form.Node(encoded: Swift.String(decoding: bytes.map { $0.bitPattern }, as: UTF8.self), in: notation)
            } catch {
                throw .mismatch
            }
            guard marks.allSatisfy({ node[$0.key] == .value($0.value) }) else { throw .mismatch }
            let value: Value.Output
            do throws(Form::Form.Error) {
                value = try coder.parse(&node)
            } catch {
                throw .malformed
            }
            input = rest
            return value
        }

        public borrowing func serialize(_ output: borrowing Value.Output, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            let texts: [Swift.String]
            do throws(Form::Form.Error) {
                texts = [try [Swift.String: Swift.String].fields.text(marks), try coder.text(copy output, in: notation)]
            } catch {
                throw .unprintable
            }
            let text = texts.filter { !$0.isEmpty }.joined(separator: "&")
            try Self.bytes.serialize(text.utf8.map(Byte.init(bitPattern:)), into: &buffer)
        }

        private static var bytes: HTTP.Body.Coded<HTTP.Body.Octets> { .init(.init(as: .formUrlEncoded)) }
    }

    extension HTTP.Body {

        public static func form<Value: Form::Form.Coded>(
            _: Value.Type,
            in notation: Form::Form.Notation = .bracketed,
            marks: [Swift.String: Swift.String]
        ) -> HTTP.Body.Marked<Value.Fields> {
            .init(Value.fields, in: notation, marks: marks)
        }
    }

    extension HTTP.Body.Marked: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Marked: Swift.Hashable where Value: Swift.Hashable {}
#endif
