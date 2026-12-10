#if Interface
    public import Byte
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public protocol Transport: Sendable {

            associatedtype Failure: Swift.Error

            associatedtype Chunks: AsyncSequence & Sendable where Chunks.Element == [Byte]

            func send(_ request: HTTP.Router.Request) async throws(Failure) -> HTTP.Router.Response

            func stream(_ request: HTTP.Router.Request) async throws(Failure) -> HTTP.Message.Response<Chunks>
        }
    }
#endif
