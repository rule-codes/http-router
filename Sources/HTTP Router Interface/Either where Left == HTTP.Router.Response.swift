#if Interface
    public import Async_Sequence
    public import Byte
    public import Either
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension Either where Left == HTTP.Router.Response, Right == HTTP.Message.Response<Async.Sequence.Witness<[Byte], HTTP.Router.Error>> {

        public func whole() async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            switch self {
            case .left(let response):
                return response

            case .right(let streamed):
                var response = HTTP.Router.Response(status: streamed.status, reason: streamed.reason, headers: streamed.headers, trailers: streamed.trailers)
                guard let chunks = streamed.content else { return response }
                var content: [Byte] = []
                for try await chunk in chunks { content += chunk }
                response.content = content
                return response
            }
        }
    }
#endif
