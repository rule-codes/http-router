#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import Operation
    public import Optic

    extension HTTP.Routed where Input: Copyable {

        public static var router: Optic<Owner.Call, Owner.Call, Input, Input>.Case.Coder<HTTP.Router.Request, HTTP.Route<Input>> {
            Optic.Case.Coder(
                Optic<Owner.Call, Owner.Call, Input, Input>.Prism(embed: { call($0) }, extract: { input(from: $0) }),
                absent: .mismatch
            ) {
                route
            }
        }
    }
#endif
