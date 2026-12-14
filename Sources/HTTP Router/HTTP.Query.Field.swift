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
            let query,
            let index = query.parameters.firstIndex(where: { HTTP.Target.decoded(query: $0.key) == name })
        else {
            guard let value = self.default else { throw .mismatch }
            return value
        }
        guard let raw = query.parameters[index].value, let value = Wrapped(HTTP.Target.decoded(query: raw)) else {
            throw .mismatch
        }
        var rest = query.parameters.map { ($0.key, $0.value) }
        rest.remove(at: index)
        input.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(rest))
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        guard output != self.default else { return }
        let (path, query) = buffer.target.remaining ?? ([] as IETF.RFC.`3986`.URI.Path, nil)
        let parameters =
            (query?.parameters.map { ($0.key, $0.value) } ?? []) + [
                (
                    HTTP.Target.encoded(query: name, allowing: .queryComponent),
                    HTTP.Target.encoded(query: output.description, allowing: .queryComponent)
                )
            ]
        buffer.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(parameters))
    }
}

extension HTTP.Target {

    static func query(_ parameters: [(Swift.String, Swift.String?)]) throws(HTTP.Router.Error) -> IETF.RFC.`3986`.URI.Query? {
        guard !parameters.isEmpty else { return nil }
        do throws(IETF.RFC.`3986`.URI.Query.Error) {
            return try IETF.RFC.`3986`.URI.Query(parameters)
        } catch {
            throw .unprintable
        }
    }
}
