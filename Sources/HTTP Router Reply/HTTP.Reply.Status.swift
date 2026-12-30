#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension HTTP.Reply {

        public struct Status<Body: Coding>
        where
            Body.Input == HTTP.Router.Response,
            Body.Buffer == HTTP.Router.Response,
            Body.Output: Copyable & Escapable,
            Body.Failure == HTTP.Router.Error
        {
            public let status: HTTP.Status

            public let body: Body

            public init(_ status: HTTP.Status, _ body: Body) {
                self.status = status
                self.body = body
            }
        }
    }

    extension HTTP.Reply.Status: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Body.Output

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Body.Output {
            guard input.status == status else {
                throw .mismatch
            }
            return try body.parse(&input)
        }
    }

    extension HTTP.Reply.Status: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Body.Output,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            buffer.status = status
            try body.serialize(output, into: &buffer)
        }
    }

    extension HTTP.Reply.Status: Coding {}

    extension HTTP.Reply.Status: Swift.Sendable where Body: Swift.Sendable {}
    extension HTTP.Reply.Status: Swift.Equatable where Body: Swift.Equatable {}
    extension HTTP.Reply.Status: Swift.Hashable where Body: Swift.Hashable {}
#endif
