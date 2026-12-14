public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Query {

    public struct Pair: Sendable, Hashable {

        public let name: Swift.String

        public let value: Swift.String

        public init(_ name: Swift.String, _ value: Swift.String) {
            self.name = name
            self.value = value
        }
    }
}

extension HTTP.Query.Pair: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        let name = self.name
        let value = self.value
        guard
            let (path, query) = input.target.remaining,
            let query,
            let index = query.parameters.firstIndex(where: {
                HTTP.Target.decoded(query: $0.key) == name && $0.value.map { HTTP.Target.decoded(query: $0) } == value
            })
        else {
            throw .mismatch
        }
        var rest = query.parameters.map { ($0.key, $0.value) }
        rest.remove(at: index)
        input.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(rest))
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        let (path, query) = buffer.target.remaining ?? ([] as IETF.RFC.`3986`.URI.Path, nil)
        let parameters =
            (query?.parameters.map { ($0.key, $0.value) } ?? []) + [
                (
                    HTTP.Target.encoded(query: name, allowing: .queryComponent),
                    HTTP.Target.encoded(query: value, allowing: .queryComponent)
                )
            ]
        buffer.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(parameters))
    }
}
