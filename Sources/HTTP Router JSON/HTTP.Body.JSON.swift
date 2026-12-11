#if JSON
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    public import JSON

    extension HTTP.Body {

        public struct JSON<Value: JSON::JSON.Coding> {

            public let coder: Value

            public init(_ coder: Value) {
                self.coder = coder
            }
        }
    }

    extension HTTP.Body.JSON: Sendable where Value: Sendable {}

    extension HTTP.Body.JSON: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value.Output

        public typealias Buffer = [Byte]

        public typealias Failure = JSON::JSON.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { HTTP.MediaType("application", "json") }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value.Output {
            let value = try coder.parse(input.span)
            input = []
            return value
        }

        public func serialize(_ output: Value.Output, into buffer: inout [Byte]) throws(Failure) {
            var text: [UInt8] = []
            try coder.serialize(output, into: &text)
            buffer.append(contentsOf: text.map(Byte.init(bitPattern:)))
        }
    }
#endif

#if JSON
    extension HTTP.Body {

        public static func json<Value: JSON::JSON.Coded>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.JSON<Value.Coder>> {
            .init(.init(Value.coder))
        }
    }
#endif
