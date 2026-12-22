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

        public static func buildPartialBlock<Part: Coding>(first part: Part) -> Part
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output == Void
        {
            part
        }

        public static func buildPartialBlock<Part: Coding>(first part: Part) -> Leading<Part>
        where
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output: Copyable & Escapable
        {
            .init(part: part)
        }

        public static func buildPartialBlock<Accumulated: Coding, Part: Coding>(
            accumulated: Accumulated,
            next part: Part
        ) -> Following<Accumulated, Part>
        where
            Accumulated.Input == HTTP.Router.Request,
            Accumulated.Buffer == HTTP.Router.Request,
            Accumulated.Failure == HTTP.Router.Error,
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Part.Output == Void,
            Accumulated.Output: Copyable & Escapable
        {
            .init(accumulated: accumulated, part: part)
        }

        public static func buildPartialBlock<Accumulated: Coding, Part: Coding>(
            accumulated: Accumulated,
            next part: Part
        ) -> Appending<Accumulated, Part>
        where
            Accumulated.Input == HTTP.Router.Request,
            Accumulated.Buffer == HTTP.Router.Request,
            Accumulated.Failure == HTTP.Router.Error,
            Part.Input == HTTP.Router.Request,
            Part.Buffer == HTTP.Router.Request,
            Part.Failure == HTTP.Router.Error,
            Accumulated.Output: Copyable & Escapable,
            Part.Output: Copyable & Escapable
        {
            .init(accumulated: accumulated, part: part)
        }

        public static func buildFinalResult<Parts: Coding>(_ parts: Parts) -> HTTP.Route<Value>
        where
            Value: Operation::Operation.Parameterized,
            Parts.Input == HTTP.Router.Request,
            Parts.Buffer == HTTP.Router.Request,
            Parts.Failure == HTTP.Router.Error,
            Parts.Output == Value.Parameters
        {
            .init(Finished(parts: parts))
        }
    }
#endif
