#if Interface
    import Operation
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public static func answer<Owner: HTTP.Interface>(
            _ request: HTTP.Router.Request,
            with implementation: Owner
        ) async -> HTTP.Router.Response {
            do throws(HTTP.Router.Error) {
                return try await Owner.response(to: request, with: implementation) ?? .init(status: .notFound)
            } catch {
                switch error {
                case .mismatch:
                    return .init(status: .notFound)

                case .malformed:
                    return .init(status: .badRequest)

                case .unprintable:
                    return .init(status: .internalServerError)
                }
            }
        }
    }
#endif
