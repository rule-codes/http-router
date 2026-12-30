#if Interface
    public import Async_Sequence
    public import Byte
    public import Either
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP.Router {

        public typealias Answer = Either<HTTP.Router.Response, HTTP.Message.Response<Async.Sequence.Witness<[Byte], HTTP.Router.Error>>>
    }
#endif
