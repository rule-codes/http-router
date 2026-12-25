#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Cases<Value>: Sendable {

            public let read: @Sendable (HTTP.Status, inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value

            public let write: @Sendable (Value, HTTP.Status, inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Void

            public init(
                reading read: @escaping @Sendable (HTTP.Status, inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value,
                writing write: @escaping @Sendable (Value, HTTP.Status, inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Void
            ) {
                self.read = read
                self.write = write
            }
        }
    }

    extension HTTP.Reply.Cases: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value {
            try read(input.status, &input)
        }

        public borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            try write(copy output, buffer.status, &buffer)
        }
    }
#endif
