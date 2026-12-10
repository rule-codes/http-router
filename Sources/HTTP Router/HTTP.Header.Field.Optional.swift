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

        public init(_ name: Swift.String) {
            self.name = .init(unchecked: name)
        }
    }
}

extension HTTP.Header.Field.Optional: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped?

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped? {
        guard !input.headers[name].isEmpty else {
            return nil
        }
        return try HTTP.Header.Field<Wrapped>(name).parse(&input)
    }

    public func serialize(_ output: Wrapped?, into buffer: inout Buffer) throws(Failure) {
        guard let output else { return }
        try HTTP.Header.Field<Wrapped>(name).serialize(output, into: &buffer)
    }
}
