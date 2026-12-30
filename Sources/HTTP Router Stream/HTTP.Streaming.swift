#if Stream && Interface && JSON
    public import Async_Sequence
    public import Either
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import JSON
    public import Operation

    extension HTTP {

        public protocol Streaming: HTTP.Answered where Output == Async.Sequence.Witness<Part, Failure> {

            associatedtype Part: Sendable

            static var stream: HTTP.Reply.Stream { get }

            static var parts: HTTP.Reply.Stream.Parts<Part> { get }
        }
    }

    extension HTTP.Streaming where Part: JSON::JSON.Coded {

        public static var parts: HTTP.Reply.Stream.Parts<Part> { .json }
    }

    extension HTTP.Streaming {

        public static func output<Transport: HTTP.Transport>(
            of request: HTTP.Router.Request,
            over transport: Transport
        ) async throws(Failure) -> Async.Sequence.Witness<Part, Failure> {
            try await opened(by: request, over: transport, as: stream, parts).body
        }

        public static func response(
            to input: Input,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            try await answer(to: input, with: owner).whole()
        }

        public static func answer(
            to input: Input,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer {
            let output: Output
            do throws(Failure) {
                output = try await run(owner, input)
            } catch {
                return try refused(error)
            }
            return .right(stream.response(writing: output, as: parts))
        }
    }
#endif
