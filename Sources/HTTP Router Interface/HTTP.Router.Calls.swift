#if Interface
    import Operation
    public import IETF_RFC_9110
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import Interface
    import Parser
    import Serializer

    extension HTTP.Router {

        public struct Calls<Owner: Interface::Interface.Structured>: Sendable {

            public init() {}
        }
    }

    extension HTTP.Router.Calls: Parsing, Serializing, Coding
    where
        Owner.Call: Copyable,
        Owner.Structure.Operations: HTTP.Router.Operations,
        Owner.Structure.Operations.Owner == Owner,
        Owner.Structure.Members: HTTP.Router.Members,
        Owner.Structure.Members.Parent == Owner
    {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Owner.Call

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call {
            var attempt = input
            do throws(HTTP.Router.Error) {
                let call = try Owner.Structure.Operations.call(reading: &attempt)
                input = attempt
                return call
            } catch {
                guard error == .mismatch else {
                    throw error
                }
            }
            return try Owner.Structure.Members.call(reading: &input)
        }

        public borrowing func serialize(
            _ output: borrowing Owner.Call,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) {
            let call = copy output
            if try Owner.Structure.Operations.request(for: call, into: &buffer) {
                return
            }
            guard try Owner.Structure.Members.request(for: call, into: &buffer) else {
                throw .unprintable
            }
        }
    }

    extension HTTP.Routable
    where
        Self: Interface::Interface.Structured,
        Call: Copyable,
        Structure.Operations: HTTP.Router.Operations,
        Structure.Operations.Owner == Self,
        Structure.Members: HTTP.Router.Members,
        Structure.Members.Parent == Self
    {

        public static var router: HTTP.Router.Calls<Self> {
            .init()
        }
    }
#endif
