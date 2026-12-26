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
            do throws(HTTP.Router.Error) {
                return try await Owner.responded(to: request, with: implementation) ?? .init(status: .notFound)
            } catch {
                return HTTP.response(failing: error)
            }
        }

        static func response(failing error: HTTP.Router.Error) -> HTTP.Router.Response {
            switch error {
            case .mismatch:
                return .init(status: .notFound)

            case .refused(let refusal):
                var response = HTTP.Router.Response(status: .badRequest)
                do throws(IETF.RFC.`9110`.Field.Error) {
                    response.headers.append(HTTP.Field(name: .contentType, value: try HTTP.Field.Value("text/plain; charset=utf-8")))
                } catch {
                    return response
                }
                response.content = refusal.description.utf8.map(Byte.init(bitPattern:))
                return response

            case .malformed:
                return .init(status: .badRequest)

            case .unprintable:
                return .init(status: .internalServerError)
            }
        }
    }
#endif
