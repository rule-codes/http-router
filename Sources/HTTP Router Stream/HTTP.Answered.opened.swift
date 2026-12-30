#if Stream && Interface && JSON
    import Async_Sequence
    import Byte
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Operation
    import Parser
    import Serializer

    extension HTTP.Answered {

        static func opened<Transport: HTTP.Transport, Part: Sendable>(
            by request: HTTP.Router.Request,
            over transport: Transport,
            as stream: HTTP.Reply.Stream,
            _ parts: HTTP.Reply.Stream.Parts<Part>
        ) async throws(Failure) -> (head: HTTP.Router.Response, body: Async.Sequence.Witness<Part, Failure>) {
            let response: HTTP.Message.Response<Transport.Chunks>
            do throws(Transport.Failure) {
                response = try await transport.stream(request)
            } catch {
                throw .unreachable(error)
            }
            guard response.status.isSuccessful else { throw try await refusal(response) }
            guard let chunks = response.content, stream.reads(response.headers) else { throw .unreadable(.malformed) }
            let body = Async.Sequence.Witness<Part, Failure> {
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
            return (.init(status: response.status, headers: response.headers), body)
        }

        static func refused(_ failure: Failure) throws(HTTP.Router.Error) -> HTTP.Router.Answer {
            var response = HTTP.Router.Response.blank
            try Failure.refusal.serialize(failure, into: &response)
            return .left(response)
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
