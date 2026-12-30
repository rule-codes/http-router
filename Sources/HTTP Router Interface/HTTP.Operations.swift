#if Interface
    public import Either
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

            static func answer(
                to request: HTTP.Router.Request,
                with owner: Owner
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer?

            static func answer(
                to call: Owner.Call,
                with owner: Owner
            ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer?
        }
    }

    extension Interface::Interface.Empty: HTTP.Operations where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public static func functions<Transport: HTTP.Transport>(over transport: Transport) {}

        public static func answer(
            to request: HTTP.Router.Request,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            nil
        }

        public static func answer(
            to call: Owner.Call,
            with owner: Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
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

        public static func answer(
            to request: HTTP.Router.Request,
            with owner: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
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
                let absent = try error.absent().placed(in: request)
                do throws(HTTP.Router.Error) {
                    if let answer = try await Tail.answer(to: request, with: owner) { return answer }
                } catch {
                    throw error.after(absent)
                }
                return try absent.unanswered()
            }
            return try await Head.answer(to: input, with: owner)
        }

        public static func answer(
            to call: Head.Owner.Call,
            with owner: Head.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            guard let input = Head.input(from: call) else {
                return try await Tail.answer(to: call, with: owner)
            }
            return try await Head.answer(to: input, with: owner)
        }
    }

    extension Interface::Interface.Join: HTTP.Operations
    where Left: HTTP.Operations, Right: HTTP.Operations, Right.Owner == Left.Owner {

        public static func functions<Transport: HTTP.Transport>(
            over transport: Transport
        ) -> Interface::Interface.Values<Left.Functions, Right.Functions> {
            .init(Left.functions(over: transport), Right.functions(over: transport))
        }

        public static func answer(
            to request: HTTP.Router.Request,
            with owner: Left.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            var absent = HTTP.Router.Error.mismatch
            do throws(HTTP.Router.Error) {
                if let answer = try await Left.answer(to: request, with: owner) { return answer }
            } catch {
                absent = try error.absent()
            }
            do throws(HTTP.Router.Error) {
                if let answer = try await Right.answer(to: request, with: owner) { return answer }
            } catch {
                throw error.after(absent)
            }
            return try absent.unanswered()
        }

        public static func answer(
            to call: Left.Owner.Call,
            with owner: Left.Owner
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            if let answer = try await Left.answer(to: call, with: owner) {
                return answer
            }
            return try await Right.answer(to: call, with: owner)
        }
    }
#endif
