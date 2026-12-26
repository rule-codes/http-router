#if Arguments && Form && JSON
    public import Coder
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Reply
    import IETF_RFC_9110
    public import JSON

    extension HTTP.Reply.Message: JSON::JSON.Coded where Headers: JSON::JSON.Coded, Body: JSON::JSON.Coded {

        public static var coder: some JSON::JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON::JSON.Object(
                    JSON::JSON.Member("status", Int.coder),
                    JSON::JSON.Member("headers", Headers.coder),
                    JSON::JSON.Member("body", Body.coder)
                ),
                forward: { (values: consuming (Int, Headers, Body)) throws(JSON::JSON.Error) in
                    Self(status: HTTP.Status(values.0), headers: values.1, body: values.2)
                },
                backward: { (value: borrowing Self) throws(JSON::JSON.Error) in (value.status.code, value.headers, value.body) }
            )
        }
    }
#endif
