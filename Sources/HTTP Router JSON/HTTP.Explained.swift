#if JSON && Interface
    public import Byte
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import IETF_RFC_9110

    extension HTTP {

        @frozen public enum Explained<Detail: HTTP.Explanation>: Swift.Error, Swift.Hashable, Sendable {

            case refused(HTTP.Status, code: Swift.String?, reason: Swift.String?, content: [Byte])
            case unreachable
            case unreadable
        }
    }

    extension HTTP.Explained: HTTP.Failure {

        public static var refusal: Refusal { Refusal() }

        public static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }

        public static func unreadable(_ error: HTTP.Router.Error) -> Self { .unreadable }
    }

    extension HTTP.Explained {

        public typealias Explanation = Detail
    }
#endif
