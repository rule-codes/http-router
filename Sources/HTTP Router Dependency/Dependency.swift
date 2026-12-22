#if Dependency
    public import Coder
    public import Dependency
    public import HTTP
    public import HTTP_Router

    extension Dependency {

        @_disfavoredOverload
        public init<Domain: HTTP.Routable>(
            _: Domain.Type,
            fileID: StaticString = #fileID,
            line: UInt = #line
        ) where Value == HTTP.Router.Shared<Domain.Router.Output> {
            self.init(HTTP.Router.Key<Domain>.self, fileID: fileID, line: line)
        }
    }
#endif
