#if Interface
    public import Operation
    import Serializer
    import Parser
    public import IETF_RFC_9110
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply

    extension HTTP {

        public protocol Operation: HTTP.Answered {

            associatedtype Reply: Coding
            where
                Reply.Input == HTTP.Router.Response,
                Reply.Buffer == HTTP.Router.Response,
                Reply.Output == Either<Self.Failure, Self.Output>,
                Reply.Failure == HTTP.Router.Error

            static var reply: Reply { get }
        }
    }

    extension HTTP.Operation {

        public static func output<Transport: HTTP.Transport>(
            of request: HTTP.Router.Request,
            over transport: Transport
        ) async throws(Failure) -> Output {
            try await output(of: request, over: transport, reading: reply)
        }

        public static func response(
            to input: Input,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            try await response(to: input, with: owner, writing: reply)
        }
    }

    extension HTTP.Operation where Output: HTTP.Reply.Coded {

        public static var reply: HTTP.Reply.Answer<Output.Reply, Failure.Refusal> {
            .init(Output.reply, or: Failure.refusal)
        }
    }

#endif
