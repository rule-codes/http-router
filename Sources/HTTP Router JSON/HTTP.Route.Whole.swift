#if JSON && Interface
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Route {

        struct Whole<Payload: Coding>
        where
            Payload.Input == HTTP.Router.Request,
            Payload.Buffer == HTTP.Router.Request,
            Payload.Failure == HTTP.Router.Error,
            Payload.Output == Value
        {

            let method: HTTP.Method.Exact

            let segments: HTTP.Segments

            let body: Payload
        }
    }

    extension HTTP.Route.Whole: Parsing, Serializing, Coding {

        typealias Input = HTTP.Router.Request

        typealias Output = Value

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value {
            try method.parse(&input)
            try segments.parse(&input)
            try HTTP.Segment.End().parse(&input)
            return try body.parse(&input)
        }

        borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try method.serialize((), into: &buffer)
            try segments.serialize((), into: &buffer)
            if buffer.target == .asterisk {
                try HTTP.Segment.End().serialize((), into: &buffer)
            }
            try body.serialize(output, into: &buffer)
        }
    }
#endif
