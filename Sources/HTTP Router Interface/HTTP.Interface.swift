#if Interface
    public import Either
    import Operation
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP {

        public protocol Interface: Interface::Interface.Structured, HTTP.Routable
        where
            Call: Copyable,
            Structure.Operations: HTTP.Operations,
            Structure.Members: HTTP.Members,
            Router == HTTP.Router.Calls<Self>
        {
            static var segments: HTTP.Segments { get }

            static func failure(answering error: HTTP.Router.Error) -> (any HTTP.Failure)?
        }
    }

    extension HTTP.Interface {

        public static var segments: HTTP.Segments { .init([]) }

        public static func failure(answering error: HTTP.Router.Error) -> (any HTTP.Failure)? { nil }
    }

    extension HTTP.Interface {

        public init<Transport: HTTP.Transport>(over transport: Transport) {
            self.init(
                functions: Structure.Operations.functions(over: transport),
                children: Structure.Members.children(over: transport)
            )
        }

        public init<Failure: Swift.Error>(
            sending send: @escaping @Sendable (HTTP.Router.Request) async throws(Failure) -> HTTP.Router.Response
        ) {
            self.init(over: HTTP.Sending(send))
        }

        public static func response(
            to request: HTTP.Router.Request,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            try await answer(to: request, with: implementation)?.whole()
        }

        public static func response(
            to call: Call,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            try await answer(to: call, with: implementation)?.whole()
        }

        public static func answer(
            to request: HTTP.Router.Request,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            do throws(HTTP.Router.Error) {
                return try await answered(to: request, with: implementation)
            } catch {
                guard case .refused = error else {
                    throw error
                }
                return nil
            }
        }

        package static func answered(
            to request: HTTP.Router.Request,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            var absent = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let answer = try await Structure.Operations.answer(to: request, with: implementation) { return answer }
            } catch {
                absent = try error.absent()
            }
            do throws(HTTP.Router.Error) {
                if let answer = try await Structure.Members.answer(to: request, in: implementation) { return answer }
            } catch {
                throw error.after(absent)
            }
            return try absent.unanswered()
        }

        public static func answer(
            to call: Call,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            if let answer = try await Structure.Operations.answer(to: call, with: implementation) {
                return answer
            }
            return try await Structure.Members.answer(to: call, in: implementation)
        }
    }
#endif
