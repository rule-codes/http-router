#if Interface
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public struct Sending<Failure: Swift.Error>: Sendable {

            public let function: @Sendable (HTTP.Router.Request) async throws(Failure) -> HTTP.Router.Response

            public init(_ function: @escaping @Sendable (HTTP.Router.Request) async throws(Failure) -> HTTP.Router.Response) {
                self.function = function
            }
        }
    }

    extension HTTP.Sending: HTTP.Transport {

        public typealias Chunks = HTTP.Sending<Never>.Whole

        public func send(_ request: HTTP.Router.Request) async throws(Failure) -> HTTP.Router.Response {
            try await function(request)
        }

        public func stream(_ request: HTTP.Router.Request) async throws(Failure) -> HTTP.Message.Response<Chunks> {
            let response = try await function(request)
            return .init(
                status: response.status,
                reason: response.reason,
                headers: response.headers,
                content: .init(response.content),
                trailers: response.trailers
            )
        }
    }
#endif
