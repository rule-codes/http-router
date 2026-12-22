#if Interface
    public import Operation
    import Serializer
    import Parser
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

    extension HTTP.Router.Operations {

        public static func call(reading request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call {
            try HTTP.Router.reading(&request) { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call in
                try call(strictly: &request)
            }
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
            do throws(HTTP.Router.Error) {
                let input = try HTTP.Router.lending(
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
                guard error == .mismatch else {
                    throw error
                }
            }
            return try Tail.call(strictly: &request)
        }

        public static func request(
            for call: Head.Owner.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> Bool {
            guard let input = Head.input(from: call) else {
                return try Tail.request(for: call, into: &buffer)
            }
            try HTTP.Router.lending(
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
#endif
