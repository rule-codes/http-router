#if Stream && Interface && JSON
    public import HTTP
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        public struct Cut: Swift.Error, Sendable, Hashable {

            public init() {}
        }
    }
#endif
