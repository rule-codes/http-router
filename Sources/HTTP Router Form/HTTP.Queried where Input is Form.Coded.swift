#if Form && Interface
    public import Form
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import Operation

    extension HTTP.Queried where Input: Form::Form.Coded {

        public static var route: HTTP.Route<Input> { asked }

        static var asked: HTTP.Route<Input> {
            HTTP.Route(HTTP.Route<Input>.Placed(Input.fields, method: method, paths: paths, names: names, allowing: allowed, admitting: admits))
        }
    }

    extension HTTP.Queried
    where
        Input: Form::Form.Coded,
        Input: Operation::Operation.Unary,
        Input.Field: Form::Form.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        public static var route: HTTP.Route<Input> { asked }
    }
#endif
