public import Coder
public import HTTP
public import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Address: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Target.Address: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = IETF.RFC.`3986`.URI

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> IETF.RFC.`3986`.URI {
        guard case .resource(let address) = input.target, Self.isReachable(address) else { throw .mismatch }
        input.target = try .relative([], isAbsolute: true, query: nil)
        return address
    }

    public func serialize(_ output: IETF.RFC.`3986`.URI, into buffer: inout Buffer) throws(Failure) {
        guard Self.isReachable(output) else { throw .unprintable }
        buffer.target = .resource(output)
    }

    private static func isReachable(_ address: IETF.RFC.`3986`.URI) -> Swift.Bool {
        guard let scheme = address.scheme?.value.lowercased(), let host = address.host else { return false }
        return (scheme == "https" || scheme == "http") && host != .registeredName("")
    }
}
