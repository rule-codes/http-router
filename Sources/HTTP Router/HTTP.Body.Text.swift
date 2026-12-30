public import Byte
public import Coder
public import HTTP
import IANA_Media_Types
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body {

    public struct Text: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Body.Text: Parsing, Serializing, Coding, HTTP.Body.Coder.`Protocol` {

    public typealias Input = [Byte]

    public typealias Output = String

    public typealias Buffer = [Byte]

    public typealias Failure = HTTP.Body.Text.Error

    public typealias Body = Never

    public static var contentType: HTTP.MediaType { .plain }

    public borrowing func parse(_ input: inout [Byte]) throws(Failure) -> String {
        guard let text = String(validating: input.map({ $0.bitPattern }), as: UTF8.self) else { throw .encoding }
        input = []
        return text
    }

    public func serialize(_ output: String, into buffer: inout [Byte]) {
        buffer.append(contentsOf: output.utf8.lazy.map(Byte.init(bitPattern:)))
    }
}
