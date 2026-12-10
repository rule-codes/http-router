#if Interface
    public import HTTP
    public import HTTP_Router
    import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import Operation

    extension HTTP {

        public protocol Acknowledged: HTTP.Answered where Output == Void {}
    }

    extension HTTP.Acknowledged {

        public static func output<Transport: HTTP.Transport>(
            of request: HTTP.Router.Request,
            over transport: Transport
        ) async throws(Failure) {
            try await output(
                of: request,
                over: transport,
                reading: HTTP.Reply.Answer(HTTP.Reply.Ignored(), or: Failure.refusal)
            )
        }

        public static func response(
            to input: Input,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            try await response(
                to: input,
                with: owner,
                writing: HTTP.Reply.Answer(HTTP.Reply.Ignored(), or: Failure.refusal)
            )
        }
    }
#endif
