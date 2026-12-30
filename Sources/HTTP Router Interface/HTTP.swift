#if Interface
    import Byte
    public import Either
    import Operation
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public static func answer<Owner: HTTP.Interface>(
            _ request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Response {
            await HTTP.response(gathering: await HTTP.answer(streaming: request, with: implementation))
        }

        public static func answer<Owner: HTTP.Interface>(
            streaming request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Answer {
            do throws(HTTP.Router.Error) {
                return HTTP.answer(answering: try await Owner.answered(to: request, with: implementation))
            } catch {
                return .left(HTTP.response(failing: error))
            }
        }

        static func answer(answering answer: HTTP.Router.Answer?) -> HTTP.Router.Answer {
            answer ?? .left(.init(status: .notFound))
        }

        static func response(gathering answer: HTTP.Router.Answer) async -> HTTP.Router.Response {
            do throws(HTTP.Router.Error) {
                return try await answer.whole()
            } catch {
                return HTTP.response(failing: error)
            }
        }

        static func response(failing error: HTTP.Router.Error) -> HTTP.Router.Response {
            switch error {
            case .mismatch:
                return .init(status: .notFound)

            case .refused(let refusal):
                return .init(
                    status: .badRequest,
                    headers: [HTTP.Field(name: .contentType, value: .init(unchecked: "text/plain; charset=utf-8"))],
                    content: refusal.description.utf8.map(Byte.init(bitPattern:))
                )

            case .malformed:
                return .init(status: .badRequest)

            case .unprintable:
                return .init(status: .internalServerError)
            }
        }
    }
#endif
