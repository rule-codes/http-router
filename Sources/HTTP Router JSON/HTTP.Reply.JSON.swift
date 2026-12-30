#if JSON && Interface
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    import IANA_Media_Types
    public import IETF_RFC_9110
    public import JSON
    public import Operation
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct JSON<Value: JSON::JSON.Coding> {

            public let coder: Value

            public init(_ coder: Value) {
                self.coder = coder
            }
        }
    }

    extension HTTP.Reply.JSON: Sendable where Value: Sendable {}

    extension HTTP.Reply.JSON: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value.Output

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value.Output {
            guard let content = input.content else {
                throw .malformed
            }
            let value: Value.Output
            do throws(JSON::JSON.Error) {
                value = try coder.parse(content.span)
            } catch {
                throw .malformed
            }
            input.content = nil
            return value
        }

        public borrowing func serialize(
            _ output: borrowing Value.Output,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            var text: [UInt8] = []
            let field: HTTP.Field
            do {
                try coder.serialize(output, into: &text)
                field = try HTTP.Field(contentType: .json)
            } catch {
                throw .unprintable
            }
            buffer.headers.remove(.contentType)
            buffer.headers.append(field)
            buffer.content = text.map(Byte.init(bitPattern:))
        }
    }

    extension HTTP.Operation where Output: JSON::JSON.Coded {

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.JSON<Output.Codec>, Failure.Refusal> {
            .init(HTTP.Reply.JSON(Output.coder), or: Failure.refusal)
        }
    }

    extension HTTP.Reply.JSON: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Reply.JSON: Swift.Hashable where Value: Swift.Hashable {}
#endif
