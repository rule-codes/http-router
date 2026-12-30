#if Either
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Success<Body: Coding>
        where
            Body.Input == HTTP.Router.Response,
            Body.Buffer == HTTP.Router.Response,
            Body.Output: Copyable & Escapable,
            Body.Failure == HTTP.Router.Error
        {
            public let body: Body

            public init(_ body: Body) {
                self.body = body
            }
        }
    }

    extension HTTP.Reply.Success: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Either<Never, Body.Output>

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(
            _ input: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) -> Either<Never, Body.Output> {
            .right(try body.parse(&input))
        }
    }

    extension HTTP.Reply.Success: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Either<Never, Body.Output>,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            try body.serialize(value(of: copy output), into: &buffer)
        }
    }

    extension HTTP.Reply.Success: Coding {}

    extension HTTP.Reply.Success: Swift.Sendable where Body: Swift.Sendable {}
    extension HTTP.Reply.Success: Swift.Equatable where Body: Swift.Equatable {}
    extension HTTP.Reply.Success: Swift.Hashable where Body: Swift.Hashable {}
#endif
