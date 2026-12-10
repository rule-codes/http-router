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
            Structure.Operations.Owner == Self,
            Structure.Operations.Functions == Structure.Functions,
            Structure.Members: HTTP.Members,
            Structure.Members.Parent == Self,
            Structure.Members.Children == Structure.Children,
            Router == HTTP.Router.Calls<Self>
        {}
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
            if let response = try await Structure.Operations.response(to: request, with: implementation) {
                return response
            }
            return try await Structure.Members.response(to: request, in: implementation)
        }
    }
#endif
