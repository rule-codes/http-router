#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Route.Builder {

        public struct Following<Accumulated: Coding, Part: Coding>
        where
            Accumulated.Input == HTTP.Router.Request,
            Accumulated.Buffer == HTTP.Router.Request,
            Accumulated.Failure == HTTP.Router.Error,
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output == Void,
            Accumulated.Output: Copyable & Escapable
        {

            let accumulated: Accumulated

            let part: Part
        }
    }

    extension HTTP.Route.Builder.Following: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Accumulated.Output

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Accumulated.Output {
            let output = try accumulated.parse(&input)
            try part.parse(&input)
            return output
        }

        public borrowing func serialize(
            _ output: borrowing Accumulated.Output,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) {
            try accumulated.serialize(output, into: &buffer)
            try part.serialize((), into: &buffer)
        }
    }

    extension HTTP.Route.Builder.Following: Swift.Sendable where Value: Swift.Sendable, Accumulated: Swift.Sendable, Part: Swift.Sendable {}
    extension HTTP.Route.Builder.Following: Swift.Equatable where Value: Swift.Equatable, Accumulated: Swift.Equatable, Part: Swift.Equatable {}
    extension HTTP.Route.Builder.Following: Swift.Hashable where Value: Swift.Hashable, Accumulated: Swift.Hashable, Part: Swift.Hashable {}
#endif
