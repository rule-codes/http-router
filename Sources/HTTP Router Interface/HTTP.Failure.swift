#if Interface
    public import Byte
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

            static func interrupted(by error: [Byte]) -> Self

            static func interrupted(by error: HTTP.Router.Response) -> Self
        }
    }

    extension HTTP.Failure {

        public static func interrupted(by error: [Byte]) -> Self {
            interrupted(by: HTTP.Router.Response(status: .internalServerError, content: error))
        }

        public static func interrupted(by error: HTTP.Router.Response) -> Self {
            var reply = error
            do throws(HTTP.Router.Error) {
                return try refusal.parse(&reply)
            } catch {
                return .unreadable(error)
            }
        }
    }
#endif
