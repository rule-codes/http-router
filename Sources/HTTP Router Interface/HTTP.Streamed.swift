#if Interface
    public import Async_Sequence
    import Parser
    public import Byte
    public import Either
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    public import Operation
    import Serializer

    extension HTTP {

        public protocol Streamed: HTTP.Answered {
            static func output<Chunks: AsyncSequence & Sendable>(
                reading response: HTTP.Message.Response<Chunks>
            ) throws(Self.Failure) -> Self.Output where Chunks.Element == [Byte]

            static func response(
                writing output: consuming Self.Output
            ) async throws(HTTP.Router.Error) -> HTTP.Message.Response<Async.Sequence.Witness<[Byte], HTTP.Router.Error>>
        }
    }

    extension HTTP.Streamed {

        public static func output<Transport: HTTP.Transport>(
            of request: HTTP.Router.Request,
            over transport: Transport
        ) async throws(Failure) -> Output {
            let response: HTTP.Message.Response<Transport.Chunks>
            do throws(Transport.Failure) {
                response = try await transport.stream(request)
            } catch {
                throw .unreachable(error)
            }
            return try output(reading: response)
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
                var response = HTTP.Router.Response.blank
                try Failure.refusal.serialize(error, into: &response)
                return .left(response)
            }
            return .right(try await response(writing: output))
        }
    }
#endif
