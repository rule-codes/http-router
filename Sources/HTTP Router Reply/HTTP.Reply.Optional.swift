#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Optional<Reply: Coding>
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

    extension HTTP.Reply.Optional: Sendable where Reply: Sendable {}

    extension HTTP.Reply.Optional: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Reply.Output?

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Reply.Output? {
            guard input.status != .noContent, input.status != .resetContent else {
                input.content = nil
                return nil
            }
            let isBare = input.status.isSuccessful && input.content?.isEmpty != false
            do throws(HTTP.Router.Error) {
                return try reply.parse(&input)
            } catch {
                guard isBare else { throw error }
                input.content = nil
                return nil
            }
        }
    }

    extension HTTP.Reply.Optional: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Reply.Output?,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let answer = copy output
            guard let answer else {
                buffer.status = .noContent
                buffer.content = nil
                return
            }
            try reply.serialize(answer, into: &buffer)
        }
    }

    extension HTTP.Reply.Optional: Coding {}

    extension HTTP.Reply.Optional: Swift.Equatable where Reply: Swift.Equatable {}
    extension HTTP.Reply.Optional: Swift.Hashable where Reply: Swift.Hashable {}
#endif
