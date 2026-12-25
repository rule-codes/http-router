public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Origin: Sendable, Hashable {

        public let address: Swift.String

        public init(_ address: Swift.String) {
            self.address = address
        }
    }
}

extension HTTP.Target.Origin: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {}

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        let (path, query) = buffer.target.written
        guard let reference = HTTP.Target.origin(path: path, query: query).reference else { throw .unprintable }
        var base = Substring(address)
        while base.hasSuffix("/") { base = base.dropLast() }
        do throws(IETF.RFC.`3986`.Error) {
            buffer.target = .resource(try IETF.RFC.`3986`.URI(base + reference))
        } catch {
            throw .unprintable
        }
    }
}
