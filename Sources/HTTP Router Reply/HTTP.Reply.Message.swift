#if Either
    public import HTTP
    import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP.Reply {

        public struct Message<Headers, Body> {

            public var status: HTTP.Status

            public var headers: Headers

            public var body: Body

            public init(status: HTTP.Status, headers: Headers, body: Body) {
                self.status = status
                self.headers = headers
                self.body = body
            }
        }
    }

    extension HTTP.Reply.Message where Headers == HTTP.Reply.Nothing {

        public init(status: HTTP.Status, body: Body) {
            self.init(status: status, headers: .init(), body: body)
        }
    }

    extension HTTP.Reply.Message where Body == HTTP.Reply.Nothing {

        public init(status: HTTP.Status, headers: Headers) {
            self.init(status: status, headers: headers, body: .init())
        }
    }

    extension HTTP.Reply.Message: Sendable where Headers: Sendable, Body: Sendable {}

    extension HTTP.Reply.Message: Equatable where Headers: Equatable, Body: Equatable {}

    extension HTTP.Reply.Message: Hashable where Headers: Hashable, Body: Hashable {}
#endif
