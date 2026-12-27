#if Either
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension HTTP.Reply {

        public struct Empty {

            public init() {}
        }
    }

    extension HTTP.Reply.Empty: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Void

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            guard input.content == nil else {
                throw .malformed
            }
        }
    }

    extension HTTP.Reply.Empty: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(_ output: Void, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            buffer.content = nil
        }
    }

    extension HTTP.Reply.Empty: Coding {}

    extension HTTP.Reply.Empty: Swift.Sendable {}
    extension HTTP.Reply.Empty: Swift.Equatable {}
    extension HTTP.Reply.Empty: Swift.Hashable {}
#endif
