#if Interface
    public import IETF_RFC_9110
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    import Serializer

    extension HTTP {

        public struct Route<Value> {

            @usableFromInline
            internal let read: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value

            @usableFromInline
            internal let write: (Value, inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Void

            @inlinable
            public init(
                parse: @escaping (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value,
                serialize: @escaping (Value, inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Void
            ) {
                self.read = parse
                self.write = serialize
            }
        }
    }

    extension HTTP.Route: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Value

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        @inlinable
        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value {
            try read(&input)
        }

        @inlinable
        public borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try write(copy output, &buffer)
        }
    }
#endif
