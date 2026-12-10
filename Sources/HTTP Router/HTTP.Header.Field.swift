public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Header {

    public struct Field<Wrapped: LosslessStringConvertible>: Sendable {

        public let name: HTTP.Field.Name

        public init(_ name: HTTP.Field.Name) {
            self.name = name
        }

        public init(_ name: Swift.String) {
            self.name = .init(unchecked: name)
        }
    }
}

extension HTTP.Header.Field: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        guard let raw = input.headers[name].first, let value = Wrapped(raw.text) else {
            throw .mismatch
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
