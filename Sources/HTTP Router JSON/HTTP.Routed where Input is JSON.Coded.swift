#if JSON && Interface
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import JSON
    public import Operation

    extension HTTP.Routed where Input: JSON::JSON.Coded {

        public static var route: HTTP.Route<Input> { coded }

        static var coded: HTTP.Route<Input> {
            HTTP.Route(
                HTTP.Route<Input>.Whole(
                    method: HTTP.Method.Exact(Self.method),
                    segments: Self.segments,
                    body: HTTP.Body.json(Input.self)
                )
            )
        }
    }

    extension HTTP.Routed
    where
        Input: JSON::JSON.Coded,
        Input: Operation::Operation.Unary,
        Input.Field: JSON::JSON.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        public static var route: HTTP.Route<Input> { coded }
    }

    extension HTTP.Routed
    where
        Input: JSON::JSON.Coded,
        Input.Parameters == Void
    {

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            method
            segments
        }
    }
#endif
