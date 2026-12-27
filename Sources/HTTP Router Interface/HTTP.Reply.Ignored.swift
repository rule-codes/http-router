#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    public import HTTP_Router_Reply
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Ignored: Sendable {

            public init() {}
        }
    }

    extension HTTP.Reply.Ignored: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Void

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            guard input.status.isSuccessful else {
                throw .malformed
            }
            input.content = nil
        }

        public borrowing func serialize(_ output: Void, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            buffer.status = .noContent
            buffer.content = nil
        }
    }

    extension HTTP.Reply.Ignored: Swift.Equatable {}
    extension HTTP.Reply.Ignored: Swift.Hashable {}
#endif
