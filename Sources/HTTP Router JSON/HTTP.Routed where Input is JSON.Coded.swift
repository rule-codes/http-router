#if JSON && Interface
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import JSON
    public import Operation

    extension HTTP.Routed where Input: JSON::JSON.Coded {

        public static var route: HTTP.Route<Input> {
            let method = HTTP.Method.Exact(Self.method)
            let segments = Self.segments
            let body = HTTP.Body.json(Input.self)
            return HTTP.Route(
                parse: { request throws(HTTP.Router.Error) in
                    try method.parse(&request)
                    try segments.parse(&request)
                    try HTTP.Segment.End().parse(&request)
                    return try body.parse(&request)
                },
                serialize: { input, request throws(HTTP.Router.Error) in
                    try method.serialize((), into: &request)
                    try segments.serialize((), into: &request)
                    if request.target == .asterisk {
                        try HTTP.Segment.End().serialize((), into: &request)
                    }
                    try body.serialize(input, into: &request)
                }
            )
        }
    }
#endif
