#if Interface
    import Operation
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP {

        public protocol Members: HTTP.Router.Members {

            associatedtype Children

            static func children<Transport: HTTP.Transport>(over transport: Transport) -> Children

            static func response(
                to request: HTTP.Router.Request,
                in parent: Parent
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        }
    }

    extension Interface::Interface.Empty: HTTP.Members where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public typealias Children = Void

        public static func children<Transport: HTTP.Transport>(over transport: Transport) {}

        public static func response(
            to request: HTTP.Router.Request,
            in parent: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            nil
        }
    }

    extension Interface::Interface.Cons: HTTP.Members
    where
        Head: Interface::Interface.Member,
        Head.Owner.Call: Copyable,
        Head.Value: HTTP.Interface,
        Tail: HTTP.Members,
        Tail.Parent == Head.Owner
    {

        public typealias Children = (Head.Value, Tail.Children)

        public static func children<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> (Head.Value, Tail.Children) {
            (Head.Value(over: transport), Tail.children(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            in parent: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            if let response = try await Head.Value.response(to: request, with: parent[keyPath: Head.path]) {
                return response
            }
            return try await Tail.response(to: request, in: parent)
        }
    }
#endif
