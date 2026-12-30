#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Parts<Headers: Coding, Content: Coding>
        where
            Headers.Input == HTTP.Router.Response,
            Headers.Buffer == HTTP.Router.Response,
            Headers.Output: Copyable & Escapable,
            Headers.Failure == HTTP.Router.Error,
            Content.Input == HTTP.Router.Response,
            Content.Buffer == HTTP.Router.Response,
            Content.Output: Copyable & Escapable,
            Content.Failure == HTTP.Router.Error
        {
            public let headers: Headers

            public let content: Content

            public let redirects: Bool

            public init(_ headers: Headers, _ content: Content, redirects: Bool = false) {
                self.headers = headers
                self.content = content
                self.redirects = redirects
            }
        }
    }

    extension HTTP.Reply.Parts: Sendable where Headers: Sendable, Content: Sendable {}

    extension HTTP.Reply.Parts: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = HTTP.Reply.Message<Headers.Output, Content.Output>

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Output {
            guard admits(input.status) else { throw .malformed }
            let status = input.status
            let headers = try headers.parse(&input)
            let body = try content.parse(&input)
            input.content = nil
            return .init(status: status, headers: headers, body: body)
        }

        public borrowing func serialize(_ output: borrowing Output, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            let reply = copy output
            guard admits(reply.status) else { throw .unprintable }
            buffer.status = reply.status
            try content.serialize(reply.body, into: &buffer)
            try headers.serialize(reply.headers, into: &buffer)
            buffer.status = reply.status
        }

        private borrowing func admits(_ status: HTTP.Status) -> Bool {
            status.isRedirection ? redirects : status.isSuccessful
        }
    }

    extension HTTP.Reply.Parts: Swift.Equatable where Headers: Swift.Equatable, Content: Swift.Equatable {}
    extension HTTP.Reply.Parts: Swift.Hashable where Headers: Swift.Hashable, Content: Swift.Hashable {}
#endif
