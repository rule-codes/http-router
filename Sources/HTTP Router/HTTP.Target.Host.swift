public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Host: Sendable, Hashable {

        public let template: Swift.String

        public let origin: Swift.String

        public init(_ template: Swift.String, from origin: Swift.String) {
            self.template = template
            self.origin = origin
        }
    }
}

extension HTTP.Target.Host {

    private var taken: [Swift.String] {
        origin.split(separator: "{").dropFirst().map { Swift.String($0.prefix { $0 != "}" }) }
    }
}

extension HTTP.Target.Host: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {}

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        let (path, query) = buffer.target.written
        guard let reference = HTTP.Target.origin(path: path, query: query).reference else { throw .unprintable }
        let from = origin.replacing("{", with: "%7B").replacing("}", with: "%7D")
        let host = try HTTP.Target.Prefix.text(template, for: buffer.headers, keeping: taken)
        do throws(IETF.RFC.`3986`.Error) {
            buffer.target = .resource(
                try IETF.RFC.`3986`.URI("//" + from + "@" + host + (reference.hasPrefix("/") ? "" : "/") + reference)
            )
        } catch {
            throw .unprintable
        }
    }
}
