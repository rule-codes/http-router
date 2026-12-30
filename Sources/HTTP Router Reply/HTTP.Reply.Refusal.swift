#if Either
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Refusal<Body: Coding>
        where
            Body.Input == HTTP.Router.Response,
            Body.Output: Swift.Error,
            Body.Buffer == HTTP.Router.Response,
            Body.Failure == HTTP.Router.Error
        {
            public let body: Body

            public init(_ body: Body) {
                self.body = body
            }
        }
    }

    extension HTTP.Reply.Refusal: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Either<Body.Output, Never>

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(
            _ input: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) -> Either<Body.Output, Never> {
            .left(try body.parse(&input))
        }
    }

    extension HTTP.Reply.Refusal: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Either<Body.Output, Never>,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            try body.serialize(value(of: copy output), into: &buffer)
        }
    }

    extension HTTP.Reply.Refusal: Coding {}

    extension HTTP.Reply.Refusal: Swift.Sendable where Body: Swift.Sendable {}
    extension HTTP.Reply.Refusal: Swift.Equatable where Body: Swift.Equatable {}
    extension HTTP.Reply.Refusal: Swift.Hashable where Body: Swift.Hashable {}
#endif
