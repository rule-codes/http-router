#if Interface
    public import HTTP
    import HTTP_Router
    public import Interface
    public import Operation

    extension HTTP {

        public protocol Routed: Interface::Interface.Operation.Declared
        where Input: Operation::Operation.Parameterized, Call: Copyable {

            @HTTP.Route<Input>.Builder
            static var route: HTTP.Route<Input> { get }
        }
    }
#endif
