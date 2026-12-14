public import Coder
public import HTTP
package import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Query {

    public struct Pairs: Sendable, Hashable {

        public let name: Swift.String?

        public init(named name: Swift.String? = nil) {
            self.name = name
        }
    }
}

extension HTTP.Query.Pairs {

    func takes(_ key: Swift.String) -> Bool {
        guard let name else { return true }
        return key == name || key.hasPrefix(name + "[")
    }
}

extension HTTP.Query.Pairs: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = [HTTP.Query.Pair]

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> [HTTP.Query.Pair] {
        guard let (path, query) = input.target.remaining, let query else {
            return []
        }
        var taken: [HTTP.Query.Pair] = []
        var rest: [(Swift.String, Swift.String?)] = []
        for parameter in query.parameters {
            let key = HTTP.Target.decoded(query: parameter.key)
            if takes(key) {
                taken.append(.init(key, parameter.value.map { HTTP.Target.decoded(query: $0) } ?? ""))
            } else {
                rest.append((parameter.key, parameter.value))
            }
        }
        input.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(rest))
        return taken
    }

    public func serialize(_ output: [HTTP.Query.Pair], into buffer: inout Buffer) throws(Failure) {
        try serialize(output, into: &buffer, allowing: .queryComponent)
    }

    package func serialize(
        _ output: [HTTP.Query.Pair],
        into buffer: inout Buffer,
        allowing allowed: IETF.RFC.`3986`.ByteSet
    ) throws(Failure) {
        guard !output.isEmpty else { return }
        guard output.allSatisfy({ takes($0.name) }) else {
            throw .unprintable
        }
        let (path, query) = buffer.target.remaining ?? ([] as IETF.RFC.`3986`.URI.Path, nil)
        let parameters =
            (query?.parameters.map { ($0.key, $0.value) } ?? [])
            + output.map {
                (
                    HTTP.Target.encoded(query: $0.name, allowing: .queryComponent),
                    HTTP.Target.encoded(query: $0.value, allowing: allowed) as Swift.String?
                )
            }
        buffer.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: try HTTP.Target.query(parameters))
    }
}
