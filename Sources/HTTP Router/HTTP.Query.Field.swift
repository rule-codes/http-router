public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Query {

    public struct Field<Wrapped: LosslessStringConvertible & Equatable & Sendable>: Sendable {

        public let name: Swift.String

        public let `default`: Wrapped?

        public init(_ name: Swift.String, default: Wrapped? = nil) {
            self.name = name
            self.default = `default`
        }
    }
}

extension HTTP.Query.Field: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        let name = self.name
        guard
            let (path, query) = input.target.remaining,
            let parameters = query?.parameters,
            let index = parameters.firstIndex(where: { HTTP.Target.decoded(query: $0.key) == name })
        else {
            guard let value = self.default else { throw .mismatch }
            return value
        }
        guard let raw = parameters[index].value, let value = Wrapped(HTTP.Target.decoded(query: raw)) else {
            throw .refused(.init(.query(name), expected: "\(Wrapped.self)"))
        }
        input.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(parameters, without: index))
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        guard output != self.default else { return }
        try buffer.target.append(query: CollectionOfOne(HTTP.Query.Pair(name, output.description)))
    }
}

extension HTTP.Target {

    static func query(
        _ parameters: [(key: Swift.String, value: Swift.String?)],
        without index: Swift.Int
    ) throws(HTTP.Router.Error) -> IETF.RFC.`3986`.URI.Query? {
        var rest: [(Swift.String, Swift.String?)] = []
        rest.reserveCapacity(parameters.count)
        for (offset, parameter) in parameters.enumerated() where offset != index {
            rest.append((parameter.key, parameter.value))
        }
        return try query(rest)
    }

    static func query(_ parameters: [(Swift.String, Swift.String?)]) throws(HTTP.Router.Error) -> IETF.RFC.`3986`.URI.Query? {
        guard !parameters.isEmpty else { return nil }
        return try printed { () throws(IETF.RFC.`3986`.URI.Query.Error) in try .init(parameters) }
    }

    static func printed(
        _ query: () throws(IETF.RFC.`3986`.URI.Query.Error) -> IETF.RFC.`3986`.URI.Query
    ) throws(HTTP.Router.Error) -> IETF.RFC.`3986`.URI.Query {
        do throws(IETF.RFC.`3986`.URI.Query.Error) {
            return try query()
        } catch {
            throw .unprintable
        }
    }
}

extension HTTP.Query.Field: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Query.Field: Swift.Hashable where Wrapped: Swift.Hashable {}
