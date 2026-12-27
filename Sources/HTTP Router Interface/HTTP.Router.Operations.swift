#if Interface
    public import Operation
    import Serializer
    import Parser
    import Pool_Unbounded
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP.Router {

        public protocol Operations: Interface::Interface.List.Operations where Owner.Call: Copyable {
            static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call

            static func request(
                for call: Owner.Call,
                into buffer: inout HTTP.Router.Request
            ) throws(HTTP.Router.Error) -> Bool
        }
    }

    extension Interface::Interface.Empty: HTTP.Router.Operations
    where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

        public static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call {
            throw .mismatch
        }

        public static func request(
            for call: Owner.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> Bool {
            false
        }
    }

    extension Interface::Interface.Cons: HTTP.Router.Operations
    where Head: HTTP.Routed, Tail: HTTP.Router.Operations, Tail.Owner == Head.Owner {

        public static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Head.Owner.Call {
            var attempt = request
            let first: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                // SAFETY: a route, and what it reads or prints, keeps no reference to the router that read or printed it.
                let input = try unsafe Pool.Unbounded.unchecked(
                    Head.self,
                    { Head.route },
                    to: {
                        (route: borrowing HTTP.Route<Head.Input>) throws(HTTP.Router.Error) -> Head.Input in
                        try route.parse(&attempt)
                    }
                )
                request = attempt
                return Head.call(input)
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                return try Tail.call(strictly: &request)
            } catch {
                throw error.after(first)
            }
        }

        public static func request(
            for call: Head.Owner.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> Bool {
            guard let input = Head.input(from: call) else {
                return try Tail.request(for: call, into: &buffer)
            }
            // SAFETY: a route, and what it reads or prints, keeps no reference to the router that read or printed it.
            try unsafe Pool.Unbounded.unchecked(
                Head.self,
                { Head.route },
                to: {
                    (route: borrowing HTTP.Route<Head.Input>) throws(HTTP.Router.Error) in
                    try route.serialize(input, into: &buffer)
                }
            )
            return true
        }
    }

    extension Interface::Interface.Join: HTTP.Router.Operations
    where Left: HTTP.Router.Operations, Right: HTTP.Router.Operations, Right.Owner == Left.Owner {

        public static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Left.Owner.Call {
            let first: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                return try Left.call(strictly: &request)
            } catch {
                guard error.isAbsent else {
                    throw error
                }
                first = error
            }
            do throws(HTTP.Router.Error) {
                return try Right.call(strictly: &request)
            } catch {
                throw error.after(first)
            }
        }

        public static func request(
            for call: Left.Owner.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> Bool {
            if try Left.request(for: call, into: &buffer) {
                return true
            }
            return try Right.request(for: call, into: &buffer)
        }
    }
#endif
