#if Stream && Interface && JSON && AmazonEventStream
    public import HTTP
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        public struct Layout: Sendable, Hashable {

            public let payload: Payload

            public let headers: [Swift.String]

            public init(payload: Payload = .whole, headers: [Swift.String] = []) {
                self.payload = payload
                self.headers = headers
            }
        }
    }
#endif
