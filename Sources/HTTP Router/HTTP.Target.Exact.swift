public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Exact: Sendable, Hashable {

        public let target: HTTP.Target

        public init(_ target: HTTP.Target) {
            self.target = target
        }
    }
}

extension HTTP.Target.Exact: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        guard input.target == target else {
            throw .mismatch
        }
        input.target = .resource(IETF.RFC.`3986`.URI(unchecked: ""))
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        buffer.target = target
    }
}
