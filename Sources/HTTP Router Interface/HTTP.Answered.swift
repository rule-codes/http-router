#if Interface
    public import Operation
    public import IETF_RFC_9110
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    public import Interface
    import Parser
    import Serializer

    extension HTTP {

        public protocol Answered: HTTP.Routed, Interface::Interface.Operation.Asynchronous where Failure: HTTP.Failure {

            static var isAddressed: Bool { get }

            static func output<Transport: HTTP.Transport>(
                of request: HTTP.Router.Request,
                over transport: Transport
            ) async throws(Self.Failure) -> Self.Output

            static func response(to input: Self.Input, with owner: Self.Owner) async throws(HTTP.Router.Error) -> HTTP.Router.Response

            static func answer(to input: Self.Input, with owner: Self.Owner) async throws(HTTP.Router.Error) -> HTTP.Router.Answer
        }
    }

    extension HTTP.Answered {

        public static var isAddressed: Bool { false }

        public static func answer(to input: Input, with owner: Owner) async throws(HTTP.Router.Error) -> HTTP.Router.Answer {
            .left(try await response(to: input, with: owner))
        }
    }

    extension HTTP.Answered {

        public static func function<Transport: HTTP.Transport>(over transport: Transport) -> Function {
            function { (input: Input) async throws(Failure) -> Output in
                let request: HTTP.Router.Request
                do throws(HTTP.Router.Error) {
                    request = try HTTP.request(route, for: input)
                } catch {
                    throw .unreadable(error)
                }
                return try await output(of: request, over: isAddressed ? transport.addressed(request) : transport)
            }
        }
    }

    extension HTTP.Answered {

        public static func output<Transport: HTTP.Transport, Reply: Coding>(
            of request: HTTP.Router.Request,
            over transport: Transport,
            reading reply: Reply
        ) async throws(Failure) -> Output
        where
            Reply.Input == HTTP.Router.Response,
            Reply.Buffer == HTTP.Router.Response,
            Reply.Output == Either<Failure, Output>,
            Reply.Failure == HTTP.Router.Error
        {
            var response: HTTP.Router.Response
            do throws(Transport.Failure) {
                response = try await transport.send(request)
            } catch {
                throw .unreachable(error)
            }
            let answer: Either<Failure, Output>
            do throws(HTTP.Router.Error) {
                answer = try reply.parse(&response)
            } catch {
                throw .unreadable(error)
            }
            switch consume answer {
            case .left(let failure):
                throw failure

            case .right(let output):
                return output
            }
        }

        public static func response<Reply: Coding>(
            to input: Input,
            with owner: Owner,
            writing reply: Reply
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response
        where
            Reply.Input == HTTP.Router.Response,
            Reply.Buffer == HTTP.Router.Response,
            Reply.Output == Either<Failure, Output>,
            Reply.Failure == HTTP.Router.Error
        {
            let answer: Either<Failure, Output>
            do throws(Failure) {
                answer = .right(try await run(owner, input))
            } catch {
                answer = .left(error)
            }
            var response = HTTP.Router.Response.blank
            try reply.serialize(answer, into: &response)
            return response
        }
    }
#endif
