#if Interface
    public import Operation
    import Serializer
    import Parser
    import Pool_Unbounded
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP {

        public protocol Operations: HTTP.Router.Operations {
            static func functions<Transport: HTTP.Transport>(over transport: Transport) -> Functions

            static func response(
                to request: HTTP.Router.Request,
                with owner: Owner
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?

            static func response(
                to call: Owner.Call,
                with owner: Owner
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        }
    }

    extension Interface::Interface.Empty: HTTP.Operations where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public static func functions<Transport: HTTP.Transport>(over transport: Transport) {}

        public static func response(
            to request: HTTP.Router.Request,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            nil
        }

        public static func response(
            to call: Owner.Call,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            nil
        }
    }

    extension Interface::Interface.Cons: HTTP.Operations
    where Head: HTTP.Answered, Tail: HTTP.Operations, Tail.Owner == Head.Owner {

        public static func functions<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> Interface::Interface.Values<Head.Function, Tail.Functions> {
            .init(Head.function(over: transport), Tail.functions(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            with owner: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var attempt = request
            let input: Head.Input
            do throws(HTTP.Router.Error) {
                // SAFETY: a route, and what it reads or prints, keeps no reference to the router that read or printed it.
                input = try unsafe Pool.Unbounded.unchecked(
                    Head.self,
                    { Head.route },
                    to: {
                        (route: borrowing HTTP.Route<Head.Input>) throws(HTTP.Router.Error) -> Head.Input in
                        try route.parse(&attempt)
                    }
                )
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                let first = error.placed(in: request)
                do throws(HTTP.Router.Error) {
                    if let response = try await Tail.response(to: request, with: owner) {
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
            return try await Head.response(to: input, with: owner)
        }

        public static func response(
            to call: Head.Owner.Call,
            with owner: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            guard let input = Head.input(from: call) else {
                return try await Tail.response(to: call, with: owner)
            }
            return try await Head.response(to: input, with: owner)
        }
    }

    extension Interface::Interface.Join: HTTP.Operations
    where Left: HTTP.Operations, Right: HTTP.Operations, Right.Owner == Left.Owner {

        public static func functions<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> Interface::Interface.Values<Left.Functions, Right.Functions> {
            .init(Left.functions(over: transport), Right.functions(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            with owner: Left.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var first = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let response = try await Left.response(to: request, with: owner) {
                    return response
                }
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                if let response = try await Right.response(to: request, with: owner) {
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
            to call: Left.Owner.Call,
            with owner: Left.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            if let response = try await Left.response(to: call, with: owner) {
                return response
            }
            return try await Right.response(to: call, with: owner)
        }
    }
#endif
