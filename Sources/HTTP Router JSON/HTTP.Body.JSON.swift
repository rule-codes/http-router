#if JSON
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import IETF_RFC_9110
    public import JSON

    extension HTTP.Body {

        public struct JSON<Value: JSON::JSON.Coding> {

            public let coder: Value

            public let contentType: HTTP.MediaType

            public init(_ coder: Value) {
                self.init(coder, as: Self.contentType)
            }

            public init(_ coder: Value, as contentType: HTTP.MediaType) {
                self.coder = coder
                self.contentType = contentType
            }

            public init(_ coder: Value, type: StaticString, subtype: StaticString) {
                self.init(
                    coder,
                    as: HTTP.MediaType(
                        type: .init(__unchecked: (), rawValue: "\(type)"),
                        subtype: .init(__unchecked: (), rawValue: "\(subtype)")
                    )
                )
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

        public static var contentType: HTTP.MediaType { .json }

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

    extension HTTP.Body.JSON: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.JSON: Swift.Hashable where Value: Swift.Hashable {}
#endif

#if JSON
    extension HTTP.Body {

        public static func json<Value: JSON::JSON.Coded>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.JSON<Value.Codec>> {
            .init(.init(Value.coder))
        }

        public static func json<Value: JSON::JSON.Coded>(
            _: Value.Type,
            type: StaticString,
            subtype: StaticString
        ) -> HTTP.Body.Coded<HTTP.Body.JSON<Value.Codec>> {
            .init(.init(Value.coder, type: type, subtype: subtype))
        }
    }
#endif
