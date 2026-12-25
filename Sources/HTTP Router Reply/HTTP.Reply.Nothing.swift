#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Nothing: Hashable, Sendable {

            public init() {}
        }
    }

    extension HTTP.Reply.Nothing: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Self

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Self { .init() }

        public borrowing func serialize(_ output: borrowing Self, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {}
    }
#endif
