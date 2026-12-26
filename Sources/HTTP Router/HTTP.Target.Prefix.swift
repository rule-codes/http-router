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

    static func write(
        _ template: Swift.String,
        for headers: HTTP.Message.Headers,
        keeping origin: Swift.String = "",
        into text: inout Swift.String
    ) throws(HTTP.Router.Error) {
        var rest = Substring(template)
        while let start = rest.firstIndex(of: "{"), let end = rest[start...].firstIndex(of: "}") {
            let name = rest[rest.index(after: start)..<end]
            text += rest[..<start]
            if Self.names(origin, include: name) {
                text += "%7B"
                text += name
                text += "%7D"
            } else {
                let values = headers[HTTP.Field.Name(unchecked: Swift.String(name))]
                guard values.count == 1, let value = values.first?.text else { throw .unprintable }
                do throws(IETF.RFC.`1123`.Domain.Label.Error) {
                    _ = try IETF.RFC.`1123`.Domain.Label(value)
                } catch {
                    throw .unprintable
                }
                text += value
            }
            rest = rest[rest.index(after: end)...]
        }
        text += rest
    }

    private static func names(_ origin: Swift.String, include name: Substring) -> Swift.Bool {
        var rest = Substring(origin)
        while let start = rest.firstIndex(of: "{") {
            rest = rest[rest.index(after: start)...]
            if rest.prefix(while: { $0 != "}" }) == name { return true }
        }
        return false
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
        var text = "//"
        text.reserveCapacity(template.utf8.count + reference.utf8.count + 3)
        try Self.write(template, for: buffer.headers, into: &text)
        if !reference.hasPrefix("/") { text += "/" }
        text += reference
        do throws(IETF.RFC.`3986`.Error) {
            buffer.target = .resource(try IETF.RFC.`3986`.URI(text))
        } catch {
            throw .unprintable
        }
    }
}
