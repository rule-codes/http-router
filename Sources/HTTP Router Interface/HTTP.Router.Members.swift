#if Interface
    import Operation
    import Serializer
    import Parser
    public import IETF_RFC_9110
    public import HTTP
    public import HTTP_Router
    public import Interface

    extension HTTP.Router {

        public protocol Members: Interface::Interface.List.Members where Parent.Call: Copyable {
            static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Parent.Call

            static func request(
                for call: Parent.Call,
                into buffer: inout HTTP.Router.Request
            ) throws(HTTP.Router.Error) -> Bool
        }
    }

    extension HTTP.Router.Members {

        public static func call(reading request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Parent.Call {
            try HTTP.Router.reading(&request) { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Parent.Call in
                try call(strictly: &request)
            }
        }
    }

    extension Interface::Interface.Empty: HTTP.Router.Members
    where Owner: Interface::Interface.Structured, Owner.Call: Copyable {

    }

    extension Interface::Interface.Cons: HTTP.Router.Members
    where
        Head: Interface::Interface.Member,
        Head.Owner.Call: Copyable,
        Head.Value.Call: Copyable,
        Head.Value.Structure.Operations: HTTP.Router.Operations,
        Head.Value.Structure.Members: HTTP.Router.Members,
        Tail: HTTP.Router.Members,
        Tail.Parent == Head.Owner
    {

        public static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Head.Owner.Call {
            var attempt = request
            do throws(HTTP.Router.Error) {
                let call = try HTTP.Router.Calls<Head.Value>.parse(strictly: &attempt)
                request = attempt
                return Head.calls.embed(call)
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
            guard let child = Head.calls.extract(call) else {
                return try Tail.request(for: call, into: &buffer)
            }
            try HTTP.Router.Calls<Head.Value>().serialize(child, into: &buffer)
            return true
        }
    }
#endif
