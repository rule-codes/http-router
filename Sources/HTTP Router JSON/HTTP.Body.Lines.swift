#if JSON
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import IETF_RFC_9110
    public import JSON

    extension HTTP.Body {

        public struct Lines<Value: JSON::JSON.Coding> {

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

    extension HTTP.Body.Lines: Sendable where Value: Sendable {}

    extension HTTP.Body.Lines: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = [Value.Output]

        public typealias Buffer = [Byte]

        public typealias Failure = JSON::JSON.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType {
            .init(
                type: .init(__unchecked: (), rawValue: "application"),
                subtype: .init(__unchecked: (), rawValue: "x-ndjson")
            )
        }

        public func parse(_ input: inout [Byte]) throws(Failure) -> [Value.Output] {
            var values: [Value.Output] = []
            for line in input.split(separator: Byte(bitPattern: UInt8(ascii: "\n"))) {
                let text = [Byte](line.last == Byte(bitPattern: UInt8(ascii: "\r")) ? line.dropLast() : line)
                if text.isEmpty { continue }
                values.append(try coder.parse(text.span))
            }
            input = []
            return values
        }

        public func serialize(_ output: [Value.Output], into buffer: inout [Byte]) throws(Failure) {
            var lines: [Byte] = []
            for value in output {
                let text: [Byte] = try coder.serialize(value)
                lines.append(contentsOf: text)
                lines.append(utf8: "\n")
            }
            buffer.append(contentsOf: lines)
        }
    }

    extension HTTP.Body {

        public static func lines<Value: JSON::JSON.Coded>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.Lines<Value.Codec>> {
            .init(.init(Value.coder))
        }

        public static func lines<Value: JSON::JSON.Coded>(
            _: Value.Type,
            type: StaticString,
            subtype: StaticString
        ) -> HTTP.Body.Coded<HTTP.Body.Lines<Value.Codec>> {
            .init(.init(Value.coder, type: type, subtype: subtype))
        }
    }

    extension HTTP.Body.Lines: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Lines: Swift.Hashable where Value: Swift.Hashable {}
#endif
