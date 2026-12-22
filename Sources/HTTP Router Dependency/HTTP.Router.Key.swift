#if Dependency
    import Coder
    import Dependency
    import HTTP
    import HTTP_Router

    extension HTTP.Router {

        enum Key<Domain: HTTP.Routable> {}
    }

    extension HTTP.Router.Key: Dependency.Key {

        typealias Value = HTTP.Router.Shared<Domain.Router.Output>

        static var liveValue: Value {
            HTTP.Router.Shared { Domain.router }
        }
    }
#endif
