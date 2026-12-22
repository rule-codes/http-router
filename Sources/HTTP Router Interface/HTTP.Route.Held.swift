#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Route {

        fileprivate final class Held<Coder: Coding>
        where
            Coder.Input == HTTP.Router.Request,
            Coder.Buffer == HTTP.Router.Request,
            Coder.Failure == HTTP.Router.Error,
            Coder.Output == Value
        {

            fileprivate let coder: Coder

            init(_ coder: Coder) {
                self.coder = coder
            }
        }

        package init<Coder: Coding>(_ coder: Coder)
        where
            Coder.Input == HTTP.Router.Request,
            Coder.Buffer == HTTP.Router.Request,
            Coder.Failure == HTTP.Router.Error,
            Coder.Output == Value
        {
            let held = Held(coder)
            self.init(parse: held.parse, serialize: held.serialize)
        }
    }
    extension HTTP.Route.Held {

        fileprivate func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value {
            try coder.parse(&input)
        }

        fileprivate func serialize(_ output: Value, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try coder.serialize(output, into: &buffer)
        }
    }
#endif
