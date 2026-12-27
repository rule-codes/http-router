#if Interface
    import Byte
    import Operation
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public static func answer<Owner: HTTP.Interface>(
            _ request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Response {
            await answer { () async throws(HTTP.Router.Error) -> HTTP.Router.Response? in
                try await Owner.responded(to: request, with: implementation)
            }
        }

        static func answer(
            _ response: () async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        ) async -> HTTP.Router.Response {
            do throws(HTTP.Router.Error) {
                return try await response() ?? .init(status: .notFound)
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
