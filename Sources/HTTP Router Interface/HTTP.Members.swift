#if Interface
    import Operation
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP {

        public protocol Members: HTTP.Router.Members {
            static func children<Transport: HTTP.Transport>(over transport: Transport) -> Children

            static func response(
                to request: HTTP.Router.Request,
                in parent: Parent
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?

            static func response(
                to call: Parent.Call,
                in parent: Parent
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        }
    }

    extension Interface::Interface.Empty: HTTP.Members where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public static func children<Transport: HTTP.Transport>(over transport: Transport) {}

        public static func response(
            to request: HTTP.Router.Request,
            in parent: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            nil
        }

        public static func response(
            to call: Owner.Call,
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

        public static func children<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> Interface::Interface.Values<Head.Value, Tail.Children> {
            .init(Head.Value(over: transport), Tail.children(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            in parent: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var first = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let response = try await Head.Value.responded(to: request, with: Head.value.get(parent)) {
                    return response
                }
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                if let response = try await Tail.response(to: request, in: parent) {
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
            to call: Head.Owner.Call,
            in parent: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            guard let child = Head.calls.extract(call) else {
                return try await Tail.response(to: call, in: parent)
            }
            return try await Head.Value.response(to: child, with: Head.value.get(parent))
        }
    }

    extension Interface::Interface.Join: HTTP.Members
    where Left: HTTP.Members, Right: HTTP.Members, Right.Parent == Left.Parent {

        public static func children<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> Interface::Interface.Values<Left.Children, Right.Children> {
            .init(Left.children(over: transport), Right.children(over: transport))
        }

        public static func response(
            to request: HTTP.Router.Request,
            in parent: Left.Parent
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            var first = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let response = try await Left.response(to: request, in: parent) {
                    return response
                }
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                if let response = try await Right.response(to: request, in: parent) {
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
            to call: Left.Parent.Call,
            in parent: Left.Parent
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            if let response = try await Left.response(to: call, in: parent) {
                return response
            }
            return try await Right.response(to: call, in: parent)
        }
    }
#endif
