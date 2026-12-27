#if Form && Interface && JSON
    public import Form
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import JSON
    public import Operation

    extension HTTP.Queried where Input: Form::Form.Coded, Input: JSON::JSON.Coded {

        public static var route: HTTP.Route<Input> { asked }
    }

    extension HTTP.Queried
    where
        Input: Form::Form.Coded,
        Input: JSON::JSON.Coded,
        Input: Operation::Operation.Unary,
        Input.Field: JSON::JSON.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        public static var route: HTTP.Route<Input> { asked }
    }

    extension HTTP.Queried
    where
        Input: Form::Form.Coded,
        Input: JSON::JSON.Coded,
        Input: Operation::Operation.Unary,
        Input.Field: Form::Form.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        public static var route: HTTP.Route<Input> { asked }
    }

    extension HTTP.Queried
    where
        Input: Form::Form.Coded,
        Input: JSON::JSON.Coded,
        Input: Operation::Operation.Unary,
        Input.Field: Form::Form.Coded,
        Input.Field: JSON::JSON.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        public static var route: HTTP.Route<Input> { asked }
    }
#endif
