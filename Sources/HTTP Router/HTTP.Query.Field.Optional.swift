public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Query.Field {

    public struct Optional: Sendable {

        public let name: Swift.String

        public init(_ name: Swift.String) {
            self.name = name
        }
    }
}

extension HTTP.Query.Field.Optional: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped?

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped? {
        let name = self.name
        guard
            let (path, query) = input.target.remaining,
            let parameters = query?.parameters,
            let index = parameters.firstIndex(where: { HTTP.Target.decoded(query: $0.key) == name })
        else {
            return nil
        }
        guard let raw = parameters[index].value, !raw.isEmpty else {
            input.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(parameters, without: index))
            return nil
        }
        return try HTTP.Query.Field<Wrapped>(name).parse(&input)
    }

    public func serialize(_ output: Wrapped?, into buffer: inout Buffer) throws(Failure) {
        guard let output else { return }
        try HTTP.Query.Field<Wrapped>(name).serialize(output, into: &buffer)
    }
}

extension HTTP.Query.Field.Optional: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Query.Field.Optional: Swift.Hashable where Wrapped: Swift.Hashable {}
