public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Header.Field {

    public struct Optional: Sendable {

        public let name: HTTP.Field.Name

        public init(_ name: HTTP.Field.Name) {
            self.name = name
        }
    }
}

extension HTTP.Header.Field.Optional: Parsing, Serializing, Coding {

    public typealias Input = Message

    public typealias Output = Wrapped?

    public typealias Buffer = Message

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped? {
        guard !input.headers[name].isEmpty else {
            return nil
        }
        return try HTTP.Header.Field<Message, Wrapped>(name).parse(&input)
    }

    public func serialize(_ output: Wrapped?, into buffer: inout Buffer) throws(Failure) {
        guard let output else { return }
        try HTTP.Header.Field<Message, Wrapped>(name).serialize(output, into: &buffer)
    }
}

extension HTTP.Header.Field.Optional: Swift.Equatable where Message: Swift.Equatable, Wrapped: Swift.Equatable {}
extension HTTP.Header.Field.Optional: Swift.Hashable where Message: Swift.Hashable, Wrapped: Swift.Hashable {}
