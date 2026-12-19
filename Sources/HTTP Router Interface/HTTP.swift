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

    #if Bearer
        public import Byte
        public import Coder
        import Either
        import HTTP_Router_Reply
        public import IETF_RFC_6750

        extension HTTP {

            public static func answer<Owner: HTTP.Interface, Identity, Reason: Coding>(
                _ request: HTTP.Router.Request,
                admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity,
                refusing reason: Reason,
                with implementation: (Identity) -> Owner
            ) async -> HTTP.Router.Response
            where
                Reason.Input == ArraySlice<Byte>,
                Reason.Output: Swift.Error,
                Reason.Buffer == [Byte]
            {
                var request = request
                let bearer: IETF.RFC.`6750`.Bearer?
                do throws(HTTP.Router.Error) {
                    bearer = try HTTP.Bearer().parse(&request)
                } catch {
                    bearer = nil
                }
                let identity: Identity
                do throws(Reason.Output) {
                    identity = try await admit(bearer)
                } catch {
                    var response = HTTP.Router.Response(status: .unauthorized)
                    do throws(HTTP.Router.Error) {
                        try HTTP.unauthorized(reason).serialize(.left(error), into: &response)
                    } catch {
                        response.content = nil
                    }
                    return response
                }
                return await HTTP.answer(request, with: implementation(identity))
            }
        }
    #endif
#endif
