public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body {

    public struct Optional<Content: Coding>
    where
        Content.Input == HTTP.Router.Request,
        Content.Buffer == HTTP.Router.Request,
        Content.Output: Copyable & Escapable,
        Content.Failure == HTTP.Router.Error
    {
        public let content: Content

        public init(_ content: Content) {
            self.content = content
        }
    }
}

extension HTTP.Body.Optional: Sendable where Content: Sendable {}

extension HTTP.Body.Optional: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Content.Output?

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Content.Output? {
        guard input.content?.isEmpty == false else {
            input.content = nil
            return nil
        }
        return try content.parse(&input)
    }

    public borrowing func serialize(
        _ output: borrowing Content.Output?,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        guard let value = copy output else { return }
        try content.serialize(value, into: &buffer)
    }
}

extension HTTP.Body.Optional: Swift.Equatable where Content: Swift.Equatable {}
extension HTTP.Body.Optional: Swift.Hashable where Content: Swift.Hashable {}
