#if Stream && Interface && JSON
    public import Async_Sequence
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import JSON
    public import Operation
    import Parser
    import Serializer

    extension HTTP {

        public protocol Headed: HTTP.Answered where Output == HTTP.Reply.Message<Headers.Output, Async.Sequence.Witness<Part, Failure>> {

            associatedtype Part: Sendable

            associatedtype Headers: Coding
            where
                Headers.Input == HTTP.Router.Response,
                Headers.Buffer == HTTP.Router.Response,
                Headers.Output: Copyable & Escapable,
                Headers.Failure == HTTP.Router.Error

            static var stream: HTTP.Reply.Stream { get }

            static var parts: HTTP.Reply.Stream.Parts<Part> { get }

            static var headers: Headers { get }
        }
    }

    extension HTTP.Headed where Part: JSON::JSON.Coded {

        public static var parts: HTTP.Reply.Stream.Parts<Part> { .json }
    }

    extension HTTP.Headed {

        public static func output<Transport: HTTP.Transport>(
            of request: HTTP.Router.Request,
            over transport: Transport
        ) async throws(Failure) -> HTTP.Reply.Message<Headers.Output, Async.Sequence.Witness<Part, Failure>> {
            var (head, body) = try await opened(by: request, over: transport, as: stream, parts)
            do throws(HTTP.Router.Error) {
                return .init(status: head.status, headers: try headers.parse(&head), body: body)
            } catch {
                throw .unreadable(error)
            }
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
            guard output.status.isSuccessful else { throw .unprintable }
            var head = HTTP.Router.Response(status: output.status)
            try headers.serialize(output.headers, into: &head)
            var response = stream.response(writing: output.body, as: parts)
            response.status = output.status
            for field in response.headers where head.headers[field.name].isEmpty { head.headers.append(field) }
            response.headers = head.headers
            return .right(response)
        }
    }
#endif
