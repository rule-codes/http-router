#if Interface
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
        }
    }

    extension HTTP.Interface {

        public static var segments: HTTP.Segments { .init([]) }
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
            do throws(HTTP.Router.Error) {
                return try await responded(to: request, with: implementation)
            } catch {
                guard case .refused = error else {
                    throw error
                }
                return nil
            }
        }

        package static func responded(
            to request: HTTP.Router.Request,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var first = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let response = try await Structure.Operations.response(to: request, with: implementation) {
                    return response
                }
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                if let response = try await Structure.Members.response(to: request, in: implementation) {
                    return response
                }
            } catch {
                throw error.after(first)
            }
            guard first == .mismatch else {
                throw first
            }
            return nil
        }

        public static func response(
            to call: Call,
            with implementation: Self
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            if let response = try await Structure.Operations.response(to: call, with: implementation) {
                return response
            }
            return try await Structure.Members.response(to: call, in: implementation)
        }
    }
#endif
