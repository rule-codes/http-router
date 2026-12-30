#if Form
    public import Byte
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import IETF_RFC_9110

    extension HTTP.Body {

        public struct Form<Value: Form::Form.Coding> {

            public let coder: Value

            public init(_ coder: Value) {
                self.coder = coder
            }
        }
    }

    extension HTTP.Body.Form: Sendable where Value: Sendable {}

    extension HTTP.Body.Form: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value.Output

        public typealias Buffer = [Byte]

        public typealias Failure = Form::Form.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .formUrlEncoded }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value.Output {
            let value = try coder.parse(Swift.String(decoding: input.map { $0.bitPattern }, as: UTF8.self))
            input = []
            return value
        }

        public func serialize(_ output: Value.Output, into buffer: inout [Byte]) throws(Failure) {
            buffer.append(contentsOf: try coder.text(output).utf8.map(Byte.init(bitPattern:)))
        }
    }

    extension HTTP.Body {

        public static func form<Value: Form::Form.Coded>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.Form<Value.Fields>> {
            .init(.init(Value.fields))
        }
    }

    extension HTTP.Body.Form: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Form: Swift.Hashable where Value: Swift.Hashable {}
#endif
