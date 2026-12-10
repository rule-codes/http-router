#if Interface
    public import Operation
    import Serializer
    import Parser
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP {

        public protocol Operations: HTTP.Router.Operations {

            associatedtype Functions

            static func functions<Transport: HTTP.Transport>(over transport: Transport) -> Functions

            static func response(
                to request: HTTP.Router.Request,
                with owner: Owner
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        }
    }

    extension Interface::Interface.Empty: HTTP.Operations where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public typealias Functions = Void

        public static func functions<Transport: HTTP.Transport>(over transport: Transport) {}

        public static func response(
            to request: HTTP.Router.Request,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            nil
        }
    }

    extension Interface::Interface.Cons: HTTP.Operations
    where Head: HTTP.Answered, Tail: HTTP.Operations, Tail.Owner == Head.Owner {

        public typealias Functions = (Head.Function, Tail.Functions)

        public static func functions<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> (Head.Function, Tail.Functions) {
            (Head.function(over: transport), Tail.functions(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            with owner: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var attempt = request
            let input: Head.Input
            do throws(HTTP.Router.Error) {
                input = try Head.route.parse(&attempt)
            } catch {
                guard error == .mismatch else {
                    throw error
                }
                return try await Tail.response(to: request, with: owner)
            }
            return try await Head.response(to: input, with: owner)
        }
    }
#endif
