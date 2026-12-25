#if Stream && Interface && JSON
    import Byte
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import JSON
    public import Operation
    import Parser

    extension HTTP {

        public protocol Streaming: HTTP.Answered where Output == HTTP.Stream<Part, Failure> {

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
        ) async throws(Failure) -> HTTP.Stream<Part, Failure> {
            let response: HTTP.Message.Response<Transport.Chunks>
            do throws(Transport.Failure) {
                response = try await transport.stream(request)
            } catch {
                throw .unreachable(error)
            }
            guard response.status.isSuccessful else { throw try await refusal(response) }
            let (stream, parts) = (stream, parts)
            guard let chunks = response.content, stream.reads(response.headers) else { throw .unreadable(.malformed) }
            return HTTP.Stream {
                var iterator = chunks.makeAsyncIterator()
                var reader = HTTP.Reply.Stream.Reader<Part, Failure>(stream, parts)
                return .init { () async throws(Failure) -> Part? in
                    try await reader.next { () async throws(Failure) -> [Byte]? in
                        do {
                            return try await iterator.next(isolation: #isolation)
                        } catch {
                            throw .unreachable(error)
                        }
                    }
                }
            }
        }

        public static func response(
            to input: Input,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            let output: Output
            do throws(Failure) {
                output = try await run(owner, input)
            } catch {
                var response = HTTP.Router.Response.blank
                try Failure.refusal.serialize(error, into: &response)
                return response
            }
            return try await stream.response(writing: output, as: parts)
        }

        private static func refusal<Chunks: AsyncSequence>(
            _ response: HTTP.Message.Response<Chunks>
        ) async throws(Failure) -> Failure where Chunks.Element == [Byte] {
            var content: [Byte]?
            if let chunks = response.content {
                var whole: [Byte] = []
                do {
                    for try await chunk in chunks { whole += chunk }
                } catch {
                    throw .unreachable(error)
                }
                content = whole
            }
            var reply = HTTP.Router.Response(status: response.status, headers: response.headers, content: content)
            do throws(HTTP.Router.Error) {
                return try Failure.refusal.parse(&reply)
            } catch {
                throw .unreadable(error)
            }
        }
    }
#endif
