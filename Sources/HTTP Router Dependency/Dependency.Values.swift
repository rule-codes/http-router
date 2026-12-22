#if Dependency
    public import Coder
    public import Dependency
    public import HTTP
    public import HTTP_Router

    extension Dependency<Never>.Values {

        @_disfavoredOverload
        public subscript<Domain: HTTP.Routable>(_: Domain.Type) -> HTTP.Router.Shared<Domain.Router.Output> {
            get { self[HTTP.Router.Key<Domain>.self] }
            set { self[HTTP.Router.Key<Domain>.self] = newValue }
        }
    }
#endif
