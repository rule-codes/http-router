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
            let first: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                let call = try HTTP.Router.Calls<Head.Value>.parse(strictly: &attempt)
                request = attempt
                return Head.calls.embed(call)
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
            guard let child = Head.calls.extract(call) else {
                return try Tail.request(for: call, into: &buffer)
            }
            try HTTP.Router.Calls<Head.Value>().serialize(child, into: &buffer)
            return true
        }
    }

    extension Interface::Interface.Join: HTTP.Router.Members
    where Left: HTTP.Router.Members, Right: HTTP.Router.Members, Right.Parent == Left.Parent {

        public static func call(strictly request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Left.Parent.Call {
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
            for call: Left.Parent.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> Bool {
            if try Left.request(for: call, into: &buffer) {
                return true
            }
            return try Right.request(for: call, into: &buffer)
        }
    }
#endif
