public import Byte
public import Coder
public import HTTP
import IANA_Media_Types
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body {

    public struct Octets: Sendable, Hashable {

        public let contentType: HTTP.MediaType

        public init() {
            self.contentType = Self.contentType
        }

        public init(as contentType: HTTP.MediaType) {
            self.contentType = contentType
        }

        public init(type: StaticString, subtype: StaticString) {
            self.init(
                as: HTTP.MediaType(
                    type: .init(__unchecked: (), rawValue: "\(type)"),
                    subtype: .init(__unchecked: (), rawValue: "\(subtype)")
                )
            )
        }
    }
}

extension HTTP.Body.Octets: Parsing, Serializing, Coding, HTTP.Body.Coder.`Protocol` {

    public typealias Input = [Byte]

    public typealias Output = [Byte]

    public typealias Buffer = [Byte]

    public typealias Failure = Never

    public typealias Body = Never

    public static var contentType: HTTP.MediaType { .octetStream }

    public borrowing func parse(_ input: inout [Byte]) -> [Byte] {
        let bytes = input
        input = []
        return bytes
    }

    public func serialize(_ output: [Byte], into buffer: inout [Byte]) {
        buffer.append(contentsOf: output)
    }
}

extension HTTP.Body.Octets {

    public static var tar: Self { .init(as: .tar) }
}
