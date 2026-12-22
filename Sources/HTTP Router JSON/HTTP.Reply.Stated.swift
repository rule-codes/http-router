#if JSON && Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import JSON
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Stated<Body: JSON::JSON.Coding, Value: Swift.Error> {

            public let coder: Body

            public let read: @Sendable (Body.Output?, HTTP.Status) -> Value

            public let write: @Sendable (Value) throws(HTTP.Router.Error) -> (HTTP.Status, Body.Output?)

            public init(
                _ coder: Body,
                reading read: @escaping @Sendable (Body.Output?, HTTP.Status) -> Value,
                writing write: @escaping @Sendable (Value) throws(HTTP.Router.Error) -> (HTTP.Status, Body.Output?)
            ) {
                self.coder = coder
                self.read = read
                self.write = write
            }
        }
    }

    extension HTTP.Reply.Stated: Sendable where Body: Sendable {}

    extension HTTP.Reply.Stated: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            let reply = copy self
            let stated: Body.Output?
            do throws(JSON::JSON.Error) {
                stated = try input.content.map { content throws(JSON::JSON.Error) in try reply.coder.parse(content.span) }
            } catch {
                stated = nil
            }
            input.content = nil
            return read(stated, input.status)
        }

        public borrowing func serialize(
            _ output: borrowing Value,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let (status, stated) = try write(copy output)
            buffer.status = status
            buffer.headers.remove(.contentType)
            guard let stated else {
                buffer.content = nil
                return
            }
            try HTTP.Reply.JSON(coder).serialize(stated, into: &buffer)
        }
    }
#endif
