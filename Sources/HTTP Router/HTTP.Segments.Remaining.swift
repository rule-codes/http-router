public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Remaining: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Segments.Remaining: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        guard let (path, query) = input.target.remaining else { return }
        input.target = try .relative([], isAbsolute: path.isAbsolute, query: query)
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {}
}
