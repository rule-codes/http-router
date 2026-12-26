public import Coder
public import HTTP
import IETF_RFC_1123
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Target {

    public struct Prefix: Sendable, Hashable {

        public let template: Swift.String

        public init(_ template: Swift.String) {
            self.template = template
        }
    }
}

extension HTTP.Target.Prefix {

    static func text(
        _ template: Swift.String,
        for headers: HTTP.Message.Headers,
        keeping kept: [Swift.String] = []
    ) throws(HTTP.Router.Error) -> Swift.String {
        var text = ""
        var rest = Substring(template)
        while let start = rest.firstIndex(of: "{"), let end = rest[start...].firstIndex(of: "}") {
            let name = Swift.String(rest[rest.index(after: start)..<end])
            if kept.contains(name) {
                text += rest[..<start] + "%7B" + name + "%7D"
            } else {
                let values = headers[HTTP.Field.Name(unchecked: name)]
                guard values.count == 1, let value = values.first?.text else { throw .unprintable }
                do throws(IETF.RFC.`1123`.Domain.Label.Error) {
                    _ = try IETF.RFC.`1123`.Domain.Label(value)
                } catch {
                    throw .unprintable
                }
                text += rest[..<start] + value
            }
            rest = rest[rest.index(after: end)...]
        }
        return text + rest
    }
}

extension HTTP.Target.Prefix: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {}

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        let (path, query) = buffer.target.written
        guard let reference = HTTP.Target.origin(path: path, query: query).reference else { throw .unprintable }
        let host = try Self.text(template, for: buffer.headers)
        do throws(IETF.RFC.`3986`.Error) {
            buffer.target = .resource(try IETF.RFC.`3986`.URI("//" + host + (reference.hasPrefix("/") ? "" : "/") + reference))
        } catch {
            throw .unprintable
        }
    }
}
