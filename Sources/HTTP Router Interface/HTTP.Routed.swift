#if Interface
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    public import Interface
    public import Operation

    extension HTTP {

        public protocol Routed: Interface::Interface.Operation.Declared
        where Input: Operation::Operation.Parameterized, Call: Copyable {

            static var method: HTTP.Method { get }

            static var segments: HTTP.Segments { get }

            @HTTP.Route<Input>.Builder
            static var route: HTTP.Route<Input> { get }
        }
    }

    extension HTTP.Routed {

        public static var method: HTTP.Method { .post }

        public static var segments: HTTP.Segments { .init(name) }

        public static var address: Swift.String {
            "/" + segments.values.joined(separator: "/")
        }
    }

    extension HTTP.Routed where Owner: HTTP.Interface {

        public static var segments: HTTP.Segments {
            .init(Owner.segments.values + [name])
        }
    }
#endif
