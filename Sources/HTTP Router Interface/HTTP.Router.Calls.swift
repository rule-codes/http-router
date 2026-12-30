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
        Owner.Structure.Members: HTTP.Router.Members
    {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Owner.Call

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call {
            try HTTP.Router.reading(&input) { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call in
                try Self.parse(strictly: &request)
            }
        }

        package static func parse(strictly input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call {
            try HTTP.Router.call(
                strictly: &input,
                { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call in
                    var attempt = request
                    let call = try Owner.Structure.Operations.call(strictly: &attempt)
                    request = attempt
                    return call
                },
                otherwise: { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Owner.Call in
                    try Owner.Structure.Members.call(strictly: &request)
                }
            )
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
        Structure.Members: HTTP.Router.Members
    {

        public static var router: HTTP.Router.Calls<Self> {
            .init()
        }
    }

    extension HTTP.Router.Calls: Swift.Equatable where Owner: Swift.Equatable {}
    extension HTTP.Router.Calls: Swift.Hashable where Owner: Swift.Hashable {}
#endif
