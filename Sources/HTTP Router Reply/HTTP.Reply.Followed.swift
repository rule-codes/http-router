#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Followed<Reply: Coding>
        where
            Reply.Input == HTTP.Router.Response,
            Reply.Buffer == HTTP.Router.Response,
            Reply.Output: Copyable & Escapable,
            Reply.Failure == HTTP.Router.Error
        {
            public let reply: Reply

            public init(_ reply: Reply) {
                self.reply = reply
            }
        }
    }

    extension HTTP.Reply.Followed: Sendable where Reply: Sendable {}

    extension HTTP.Reply.Followed: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Reply.Output?

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Reply.Output? {
            guard !input.status.isRedirection else {
                input.content = nil
                return nil
            }
            return try reply.parse(&input)
        }
    }

    extension HTTP.Reply.Followed: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Reply.Output?,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let answer = copy output
            guard let answer else {
                buffer.status = .found
                buffer.content = nil
                return
            }
            try reply.serialize(answer, into: &buffer)
        }
    }

    extension HTTP.Reply.Followed: Coding {}

    extension HTTP.Reply.Followed: Swift.Equatable where Reply: Swift.Equatable {}
    extension HTTP.Reply.Followed: Swift.Hashable where Reply: Swift.Hashable {}
#endif
