#if Form && Interface
    extension HTTP.Router.Laws {
        public static func addresses<Queried: HTTP.Queried>(
            _: Queried.Type,
            _ field: Queried.Input.Field
        ) throws(HTTP.Router.Error) -> Bool
        where
            Queried.Input: Operation::Operation.Unary,
            Queried.Input.Field: Form::Form.Coded,
            Queried.Input.Parameters == (Void, Queried.Input.Field)
        {
            let target: HTTP.Target
            do {
                target = try HTTP.Target(Queried.address(field))
            } catch {
                return false
            }
            return Queried.addressed(HTTP.Router.Request(method: Queried.method, target: target))
        }
    }
#endif
