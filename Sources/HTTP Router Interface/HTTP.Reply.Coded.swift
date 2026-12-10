#if Interface
    public import IETF_RFC_9110
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply

    extension HTTP.Reply {

        public protocol Coded {

            associatedtype Reply: Coding
            where
                Reply.Input == HTTP.Router.Response,
                Reply.Buffer == HTTP.Router.Response,
                Reply.Output == Self,
                Reply.Failure == HTTP.Router.Error

            static var reply: Reply { get }
        }
    }
#endif
