public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Header {

    public struct Exact<Message: HTTP.Message.`Protocol`>: Sendable, Hashable {

        public let name: HTTP.Field.Name

        public let value: HTTP.Field.Value

        public init(_ name: HTTP.Field.Name, _ value: HTTP.Field.Value) {
            self.name = name
            self.value = value
        }
    }
}

extension HTTP.Header.Exact: Parsing, Serializing, Coding {

    public typealias Input = Message

    public typealias Output = Void

    public typealias Buffer = Message

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        let value = self.value
        guard input.headers[name].contains(where: { $0.text == value.text }) else {
            throw .mismatch
        }
        input.headers.remove(name)
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        buffer.headers.remove(name)
        buffer.headers.append(HTTP.Field(name: name, value: value))
    }
}
