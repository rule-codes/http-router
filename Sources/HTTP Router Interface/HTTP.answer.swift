#if Interface && Bearer
    public import Byte
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    import HTTP_Router_Reply
    public import IETF_RFC_6750
    public import IETF_RFC_9110
    import Operation
    public import Secret
    import Serializer
    import Parser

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
            await HTTP.response(
                gathering: await HTTP.answer(
                    streaming: request,
                    admitting: admit,
                    refusing: reason,
                    with: implementation
                ),
                of: Owner.self
            )
        }

        public static func answer<Owner: HTTP.Interface, Identity, Reason: Coding>(
            streaming request: HTTP.Router.Request,
            admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity,
            refusing reason: Reason,
            with implementation: (Identity) -> Owner
        ) async -> HTTP.Router.Answer
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            await HTTP.answer(
                streaming: request,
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
            await HTTP.response(
                gathering: await HTTP.answer(
                    streaming: request,
                    gating: gated,
                    admitting: admit,
                    refusing: reason,
                    with: implementation
                ),
                of: Owner.self
            )
        }

        public static func answer<Owner: HTTP.Interface, Identity, Reason: Coding>(
            streaming request: HTTP.Router.Request,
            gating gated: (Owner.Call) -> Bool,
            admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Reason.Output) -> Identity,
            refusing reason: Reason,
            with implementation: (Identity?) -> Owner
        ) async -> HTTP.Router.Answer
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            await HTTP.answer(
                streaming: request,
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
            await HTTP.response(
                gathering: await HTTP.answer(
                    streaming: request,
                    admitting: secret,
                    otherwise: refused,
                    refusing: refusal,
                    with: implementation
                ),
                of: Owner.self
            )
        }

        public static func answer<Owner: HTTP.Interface, Refusal: Coding>(
            streaming request: HTTP.Router.Request,
            admitting secret: Secret.Token,
            otherwise refused: Refusal.Output,
            refusing refusal: Refusal,
            with implementation: Owner
        ) async -> HTTP.Router.Answer
        where
            Refusal.Input == HTTP.Router.Response,
            Refusal.Output: Swift.Error,
            Refusal.Buffer == HTTP.Router.Response,
            Refusal.Failure == HTTP.Router.Error
        {
            await HTTP.answer(
                streaming: request,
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
            await HTTP.response(
                gathering: await HTTP.answer(
                    streaming: request,
                    admitting: admit,
                    refusing: refusal,
                    with: implementation
                ),
                of: Owner.self
            )
        }

        public static func answer<Owner: HTTP.Interface, Identity, Refusal: Coding>(
            streaming request: HTTP.Router.Request,
            admitting admit: (IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity,
            refusing refusal: Refusal,
            with implementation: (Identity) -> Owner
        ) async -> HTTP.Router.Answer
        where
            Refusal.Input == HTTP.Router.Response,
            Refusal.Output: Swift.Error,
            Refusal.Buffer == HTTP.Router.Response,
            Refusal.Failure == HTTP.Router.Error
        {
            await HTTP.answer(
                streaming: request,
                deciding: { (_: Owner.Call, bearer: IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity in
                    try await admit(bearer)
                },
                refusing: refusal,
                with: implementation
            )
        }

        private static func answer<Owner: HTTP.Interface, Identity, Refusal: Coding>(
            streaming request: HTTP.Router.Request,
            deciding admit: (Owner.Call, IETF.RFC.`6750`.Bearer?) async throws(Refusal.Output) -> Identity,
            refusing refusal: Refusal,
            with implementation: (Identity) -> Owner
        ) async -> HTTP.Router.Answer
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
                return .left(HTTP.response(failing: error.placed(in: original), of: Owner.self))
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
                return .left(response)
            }
            do throws(HTTP.Router.Error) {
                return HTTP.answer(answering: try await Owner.answer(to: call, with: implementation(identity)), of: Owner.self)
            } catch {
                return .left(HTTP.response(failing: error, of: Owner.self))
            }
        }
    }
#endif
