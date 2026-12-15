#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Carried<Redirect: Coding, Body: Coding>
        where
            Redirect.Input == HTTP.Router.Response,
            Redirect.Buffer == HTTP.Router.Response,
            Redirect.Output: Copyable & Escapable,
            Redirect.Failure == HTTP.Router.Error,
            Body.Input == HTTP.Router.Response,
            Body.Output: Copyable & Escapable,
            Body.Buffer == HTTP.Router.Response,
            Body.Failure == HTTP.Router.Error
        {
            public let redirect: Redirect

            public let body: Body

            public let page: @Sendable (Body.Output) throws(HTTP.Router.Error) -> Redirect.Output

            public init(
                _ redirect: Redirect,
                _ body: Body,
                page: @escaping @Sendable (Body.Output) throws(HTTP.Router.Error) -> Redirect.Output
            ) {
                self.redirect = redirect
                self.body = body
                self.page = page
            }
        }
    }

    extension HTTP.Reply.Carried: Sendable where Redirect: Sendable, Body: Sendable {}

    extension HTTP.Reply.Carried: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Body.Output

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Body.Output {
            _ = try redirect.parse(&input)
            return try body.parse(&input)
        }
    }

    extension HTTP.Reply.Carried: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Body.Output,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            try redirect.serialize(try page(copy output), into: &buffer)
            try body.serialize(output, into: &buffer)
        }
    }

    extension HTTP.Reply.Carried: Coding {}
#endif
