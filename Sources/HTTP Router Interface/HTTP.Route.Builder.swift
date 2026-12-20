#if Interface
    import Serializer
    import Parser
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Operation

    extension HTTP.Route {

        @resultBuilder
        public enum Builder {}
    }

    extension HTTP.Route.Builder {

        public static func buildExpression<Part: Coding>(_ part: Part) -> Part
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error
        {
            part
        }

        public static func buildExpression(_ method: HTTP.Method) -> HTTP.Method.Exact {
            .init(method)
        }

        public static func buildExpression(_ target: HTTP.Target) -> HTTP.Target.Exact {
            .init(target)
        }

        public static func buildExpression(_ segments: Swift.String) -> HTTP.Segments {
            .init(segments)
        }

        public static func buildExpression<Wrapped: LosslessStringConvertible>(
            _ parameter: KeyPath<Value, Wrapped>
        ) -> HTTP.Segment.Value<Wrapped> {
            .init()
        }

        public static func buildExpression(_ parameter: KeyPath<Value, IETF.RFC.`3986`.URI.Path>) -> HTTP.Segments.Path {
            .init()
        }

        public static func buildPartialBlock<Part: Coding>(first part: Part) -> HTTP.Route<Void>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output == Void
        {
            .init(
                parse: { input throws(HTTP.Router.Error) in try part.parse(&input) },
                serialize: { _, buffer throws(HTTP.Router.Error) in try part.serialize((), into: &buffer) }
            )
        }

        public static func buildPartialBlock<Part: Coding>(first part: Part) -> HTTP.Route<(Void, Part.Output)>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error
        {
            .init(
                parse: { input throws(HTTP.Router.Error) in ((), try part.parse(&input)) },
                serialize: { parts, buffer throws(HTTP.Router.Error) in try part.serialize(parts.1, into: &buffer) }
            )
        }

        public static func buildPartialBlock<Parts, Part: Coding>(
            accumulated: HTTP.Route<Parts>,
            next part: Part
        ) -> HTTP.Route<Parts>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output == Void
        {
            .init(
                parse: { input throws(HTTP.Router.Error) in
                    let parts = try accumulated.parse(&input)
                    try part.parse(&input)
                    return parts
                },
                serialize: { parts, buffer throws(HTTP.Router.Error) in
                    try accumulated.serialize(parts, into: &buffer)
                    try part.serialize((), into: &buffer)
                }
            )
        }

        public static func buildPartialBlock<Parts, Part: Coding>(
            accumulated: HTTP.Route<Parts>,
            next part: Part
        ) -> HTTP.Route<(Parts, Part.Output)>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error
        {
            .init(
                parse: { input throws(HTTP.Router.Error) in
                    let parts = try accumulated.parse(&input)
                    return (parts, try part.parse(&input))
                },
                serialize: { parts, buffer throws(HTTP.Router.Error) in
                    try accumulated.serialize(parts.0, into: &buffer)
                    try part.serialize(parts.1, into: &buffer)
                }
            )
        }

        public static func buildFinalResult(_ parts: HTTP.Route<Value.Parameters>) -> HTTP.Route<Value>
        where Value: Operation::Operation.Parameterized {
            .init(
                parse: { input throws(HTTP.Router.Error) in
                    let parameters = try parts.parse(&input)
                    try HTTP.Segment.End().parse(&input)
                    return Value(parameters: parameters)
                },
                serialize: { value, buffer throws(HTTP.Router.Error) in
                    try parts.serialize(value.parameters, into: &buffer)
                    if buffer.target == .asterisk {
                        try HTTP.Segment.End().serialize((), into: &buffer)
                    }
                }
            )
        }
    }
#endif
