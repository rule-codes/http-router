#if Interface
    public import HTTP
    import HTTP_Router
    import IETF_RFC_9110
    public import Operation

    extension HTTP.Routed where Input.Parameters == Void {

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            method
            segments
        }
    }
#endif
