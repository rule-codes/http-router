public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Rest<Wrapped: LosslessStringConvertible>: Sendable {

        public init() {}
    }
}

extension HTTP.Target.Rest: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        guard let (path, query) = input.target.remaining, !path.segments.isEmpty else {
            throw .mismatch
        }
        var text = path.segments.joined(separator: "/")
        if let query {
            text += "?" + query.rawValue
        }
        guard let value = Wrapped(text) else {
            throw .malformed
        }
        input.target = try .relative([], isAbsolute: path.isAbsolute, query: nil)
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        let text = output.description
        let mark = text.firstIndex(of: "?")
        let head = if let mark { text[..<mark] } else { Substring(text) }
        let segments = head.split(separator: "/", omittingEmptySubsequences: false).map(Swift.String.init)
        var query: IETF.RFC.`3986`.URI.Query? = nil
        if let mark {
            let rest = text[text.index(after: mark)...]
            query = try HTTP.Target.printed { () throws(IETF.RFC.`3986`.URI.Query.Error) in try .init(rest) }
        }
        let (path, before) = buffer.target.written
        guard before == nil, !segments.isEmpty else {
            throw .unprintable
        }
        buffer.target = try .relative(path.segments + segments, isAbsolute: true, query: query)
    }
}

extension HTTP.Target.Rest: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Target.Rest: Swift.Hashable where Wrapped: Swift.Hashable {}
