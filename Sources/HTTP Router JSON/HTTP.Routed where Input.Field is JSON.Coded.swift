#if JSON && Interface
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import JSON
    public import Operation

    extension HTTP.Routed
    where
        Input: Operation::Operation.Unary,
        Input.Field: JSON::JSON.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            method
            segments
            HTTP.Body.json(Input.Field.self)
        }
    }
#endif
