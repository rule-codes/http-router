#if Interface
    public import IETF_RFC_9110
    public import Coder
    public import HTTP
    public import HTTP_Router

    extension HTTP {

        public protocol Failure: Swift.Error {

            associatedtype Refusal: Coding
            where
                Refusal.Input == HTTP.Router.Response,
                Refusal.Buffer == HTTP.Router.Response,
                Refusal.Output == Self,
                Refusal.Failure == HTTP.Router.Error

            static var refusal: Refusal { get }

            static func unreachable(_ error: any Swift.Error) -> Self

            static func unreadable(_ error: HTTP.Router.Error) -> Self
        }
    }
#endif
