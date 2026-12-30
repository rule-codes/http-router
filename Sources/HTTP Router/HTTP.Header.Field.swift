public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Header {

    public struct Field<Message: HTTP.Message.`Protocol`, Wrapped: LosslessStringConvertible>: Sendable {

        public let name: HTTP.Field.Name

        public init(_ name: HTTP.Field.Name) {
            self.name = name
        }
    }
}

extension HTTP.Header.Field: Parsing, Serializing, Coding {

    public typealias Input = Message

    public typealias Output = Wrapped

    public typealias Buffer = Message

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        guard let raw = input.headers[name].first else {
            throw .mismatch
        }
        guard let value = Wrapped(raw.text) else {
            guard Message.self == HTTP.Router.Request.self else { throw .mismatch }
            throw .refused(.init(.header(name.description), expected: "\(Wrapped.self)"))
        }
        input.headers.remove(name)
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        let value: HTTP.Field.Value
        do {
            value = try HTTP.Field.Value(output.description)
        } catch {
            throw .unprintable
        }
        buffer.headers.remove(name)
        buffer.headers.append(HTTP.Field(name: name, value: value))
    }
}

extension HTTP.Header.Field: Swift.Equatable where Message: Swift.Equatable, Wrapped: Swift.Equatable {}
extension HTTP.Header.Field: Swift.Hashable where Message: Swift.Hashable, Wrapped: Swift.Hashable {}
