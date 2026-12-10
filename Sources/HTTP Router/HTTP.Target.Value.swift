public import Coder
public import HTTP
public import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Value: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Target.Value: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = IETF.RFC.`3986`.URI

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> IETF.RFC.`3986`.URI {
        guard case .resource(let uri) = input.target else {
            throw .mismatch
        }
        input.target = .resource(IETF.RFC.`3986`.URI(unchecked: ""))
        return uri
    }

    public func serialize(_ output: IETF.RFC.`3986`.URI, into buffer: inout Buffer) throws(Failure) {
        buffer.target = .resource(output)
    }
}
