#if Interface
    public import Byte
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

    #if Bearer
        public import Coder
        import HTTP_Router_Reply
        public import IETF_RFC_6750
        public import Secret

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
                await HTTP.answer(
                    request,
                    deciding: { (_: Owner.Call, bearer: IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity in
                        try await admit(bearer)
                    },
                    refusing: HTTP.unauthorized(reason).body,
                    with: implementation
                )
            }

            public static func answer<Owner: HTTP.Interface, Identity, Reason: Coding>(
                _ request: HTTP.Router.Request,
                gating gated: (Owner.Call) -> Bool,
                admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity,
                refusing reason: Reason,
                with implementation: (Identity?) -> Owner
            ) async -> HTTP.Router.Response
            where
                Reason.Input == ArraySlice<Byte>,
                Reason.Output: Swift.Error,
                Reason.Buffer == [Byte]
            {
                await HTTP.answer(
                    request,
                    deciding: { (call: Owner.Call, bearer: IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity? in
                        guard gated(call) else {
                            return nil
                        }
                        return try await admit(bearer)
                    },
                    refusing: HTTP.unauthorized(reason).body,
                    with: implementation
                )
            }

            public static func answer<Owner: HTTP.Interface, Refusal: Coding>(
                _ request: HTTP.Router.Request,
                admitting secret: Secret.Token,
                otherwise refused: Refusal.Output,
                refusing refusal: Refusal,
                with implementation: Owner
            ) async -> HTTP.Router.Response
            where
                Refusal.Input == HTTP.Router.Response,
                Refusal.Output: Swift.Error,
                Refusal.Buffer == HTTP.Router.Response,
                Refusal.Failure == HTTP.Router.Error
            {
                await HTTP.answer(
                    request,
                    admitting: { (bearer: IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) in
                        guard let bearer, !secret.text.isEmpty, Secret.Token(bearer.token) == secret else { throw refused }
                    },
                    refusing: refusal,
                    with: { (_: Swift.Void) in implementation }
                )
            }

            public static func answer<Owner: HTTP.Interface, Identity, Refusal: Coding>(
                _ request: HTTP.Router.Request,
                admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity,
                refusing refusal: Refusal,
                with implementation: (Identity) -> Owner
            ) async -> HTTP.Router.Response
            where
                Refusal.Input == HTTP.Router.Response,
                Refusal.Output: Swift.Error,
                Refusal.Buffer == HTTP.Router.Response,
                Refusal.Failure == HTTP.Router.Error
            {
                await HTTP.answer(
                    request,
                    deciding: { (_: Owner.Call, bearer: IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity in
                        try await admit(bearer)
                    },
                    refusing: refusal,
                    with: implementation
                )
            }

            private static func answer<Owner: HTTP.Interface, Identity, Refusal: Coding>(
                _ request: HTTP.Router.Request,
                deciding admit: (Owner.Call, IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity,
                refusing refusal: Refusal,
                with implementation: (Identity) -> Owner
            ) async -> HTTP.Router.Response
            where
                Refusal.Input == HTTP.Router.Response,
                Refusal.Output: Swift.Error,
                Refusal.Buffer == HTTP.Router.Response,
                Refusal.Failure == HTTP.Router.Error
            {
                let original = request
                var request = request
                let bearer: IETF.RFC.`6750`.Bearer?
                do throws(HTTP.Router.Error) {
                    bearer = try HTTP.Bearer().parse(&request)
                } catch {
                    bearer = nil
                }
                let call: Owner.Call
                do throws(HTTP.Router.Error) {
                    call = try Owner.router.parse(&request)
                } catch {
                    return HTTP.response(failing: error.placed(in: original))
                }
                let identity: Identity
                do throws(Refusal.Output) {
                    identity = try await admit(call, bearer)
                } catch {
                    var response = HTTP.Router.Response(status: .unauthorized)
                    do throws(HTTP.Router.Error) {
                        try refusal.serialize(error, into: &response)
                    } catch {
                        response.content = nil
                    }
                    return response
                }
                do throws(HTTP.Router.Error) {
                    if let response = try await Owner.response(to: call, with: implementation(identity)) {
                        return response
                    }
                    return .init(status: .notFound)
                } catch {
                    return HTTP.response(failing: error)
                }
            }
        }
    #endif
#endif
