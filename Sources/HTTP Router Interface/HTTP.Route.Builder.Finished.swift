#if Interface
    import Coder
    import HTTP
    import HTTP_Router
    import IETF_RFC_9110
    import Operation
    import Parser
    import Serializer

    extension HTTP.Route.Builder {

        struct Finished<Parts: Coding>
        where
            Value: Operation::Operation.Parameterized,
            Parts.Input == HTTP.Router.Request,
            Parts.Buffer == HTTP.Router.Request,
            Parts.Failure == HTTP.Router.Error,
            Parts.Output == Value.Parameters
        {

            let parts: Parts
        }
    }

    extension HTTP.Route.Builder.Finished: Parsing, Serializing, Coding {

        typealias Input = HTTP.Router.Request

        typealias Output = Value

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value {
            let parameters: Value.Parameters
            do throws(HTTP.Router.Error) {
                parameters = try parts.parse(&input)
            } catch {
                if case .refused(let refusal) = error, case .path = refusal.place {
                    throw error
                }
                try HTTP.Segment.End().parse(&input)
                throw error
            }
            try HTTP.Segment.End().parse(&input)
            return Value(parameters: parameters)
        }

        borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try parts.serialize((copy output).parameters, into: &buffer)
            if buffer.target == .asterisk {
                try HTTP.Segment.End().serialize((), into: &buffer)
            }
        }
    }
#endif
