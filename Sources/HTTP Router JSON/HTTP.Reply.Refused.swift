#if JSON && Interface
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    import IANA_Media_Types
    public import IETF_RFC_9110
    public import JSON
    import Parser
    import Serializer

    extension HTTP.Failure where Self: JSON::JSON.Coded {

        public static var refusal: HTTP.Reply.Refused<Self> { .init() }
    }

    extension HTTP.Failure where Self: JSON::JSON.Coded, Refusal == HTTP.Reply.Refused<Self> {

        public static func interrupted(by error: [Byte]) -> Self {
            do throws(JSON::JSON.Error) {
                return try coder.parse(error.span)
            } catch {
                return .unreadable(.malformed)
            }
        }
    }

    extension HTTP.Reply {

        public struct Refused<Value: HTTP.Failure & JSON::JSON.Coded>: Sendable {

            public let status: (@Sendable (Value) -> HTTP.Status)?

            public init() {
                self.status = nil
            }

            public init(status: @escaping @Sendable (Value) -> HTTP.Status) {
                self.status = status
            }
        }
    }

    extension HTTP.Reply.Refused: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value {
            guard input.status.isClientError || input.status.isServerError else {
                throw .mismatch
            }
            guard let content = input.content else {
                throw .malformed
            }
            let value: Value
            do throws(JSON::JSON.Error) {
                value = try Value.coder.parse(content.span)
            } catch {
                throw .malformed
            }
            guard status.map({ status in status(value) == input.status }) ?? true else {
                throw .malformed
            }
            input.content = nil
            return value
        }

        public borrowing func serialize(
            _ output: borrowing Value,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let value = copy output
            var text: [UInt8] = []
            let field: HTTP.Field
            do {
                try Value.coder.serialize(value, into: &text)
                field = try HTTP.Field(contentType: .json)
            } catch {
                throw .unprintable
            }
            buffer.status = status.map { status in status(value) } ?? .badRequest
            buffer.headers.remove(.contentType)
            buffer.headers.append(field)
            buffer.content = text.map(Byte.init(bitPattern:))
        }
    }
#endif
