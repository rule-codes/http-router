public import Byte
public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body {

    public struct Bytes: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Body.Bytes: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = [Byte]

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) -> [Byte] {
        let bytes = input.content ?? []
        input.content = nil
        return bytes
    }

    public func serialize(_ output: [Byte], into buffer: inout Buffer) {
        buffer.content = output.isEmpty ? nil : output
    }
}
