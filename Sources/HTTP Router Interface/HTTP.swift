#if Interface
    import Byte
    public import Either
    import Operation
    import Serializer
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public static func answer<Owner: HTTP.Interface>(
            _ request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Response {
            await HTTP.response(gathering: await HTTP.answer(streaming: request, with: implementation), of: Owner.self)
        }

        public static func answer<Owner: HTTP.Interface>(
            streaming request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Answer {
            do throws(HTTP.Router.Error) {
                return HTTP.answer(answering: try await Owner.answered(to: request, with: implementation), of: Owner.self)
            } catch {
                return .left(HTTP.response(failing: error, of: Owner.self))
            }
        }

        static func answer<Owner: HTTP.Interface>(
            answering answer: HTTP.Router.Answer?,
            of _: Owner.Type
        ) -> HTTP.Router.Answer {
            answer ?? .left(HTTP.response(failing: .mismatch, of: Owner.self))
        }

        static func response<Owner: HTTP.Interface>(
            gathering answer: HTTP.Router.Answer,
            of _: Owner.Type
        ) async -> HTTP.Router.Response {
            do throws(HTTP.Router.Error) {
                return try await answer.whole()
            } catch {
                return HTTP.response(failing: error, of: Owner.self)
            }
        }

        static func response<Owner: HTTP.Interface>(
            failing error: HTTP.Router.Error,
            of _: Owner.Type
        ) -> HTTP.Router.Response {
            let plain = HTTP.response(failing: error)
            guard let failure = Owner.failure(answering: error) else { return plain }
            return HTTP.response(refusing: failure, at: plain.status) ?? plain
        }

        private static func response<Failure: HTTP.Failure>(
            refusing failure: Failure,
            at status: HTTP.Status
        ) -> HTTP.Router.Response? {
            var response = HTTP.Router.Response(status: status)
            do throws(HTTP.Router.Error) {
                try Failure.refusal.serialize(failure, into: &response)
            } catch {
                return nil
            }
            return response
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
