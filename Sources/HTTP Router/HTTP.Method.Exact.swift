public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Method {

    public struct Exact: Sendable, Hashable {

        public let method: HTTP.Method

        public init(_ method: HTTP.Method) {
            self.method = method
        }
    }
}

extension HTTP.Method.Exact: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        guard input.method == method || (method == .get && input.method == .head) else {
            throw .mismatch
        }
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        buffer.method = method
    }
}
