#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Route.Builder {

        public struct Leading<Part: Coding>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output: Copyable & Escapable
        {

            let part: Part
        }
    }

    extension HTTP.Route.Builder.Leading: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = (Void, Part.Output)

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> (Void, Part.Output) {
            ((), try part.parse(&input))
        }

        public borrowing func serialize(
            _ output: borrowing (Void, Part.Output),
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) {
            try part.serialize(output.1, into: &buffer)
        }
    }

    extension HTTP.Route.Builder.Leading: Swift.Sendable where Value: Swift.Sendable, Part: Swift.Sendable {}
    extension HTTP.Route.Builder.Leading: Swift.Equatable where Value: Swift.Equatable, Part: Swift.Equatable {}
    extension HTTP.Route.Builder.Leading: Swift.Hashable where Value: Swift.Hashable, Part: Swift.Hashable {}
#endif
