public import Coder
public import HTTP
public import IETF_RFC_3986
public import IETF_RFC_9110

extension Coder.Builder where Input == HTTP.Router.Request, Buffer == HTTP.Router.Request {

    public static func buildExpression(_ method: HTTP.Method) -> HTTP.Method.Exact {
        .init(method)
    }

    public static func buildExpression(_ target: HTTP.Target) -> HTTP.Target.Exact {
        .init(target)
    }

    public static func buildExpression(_ uri: IETF.RFC.`3986`.URI) -> HTTP.Target.Exact {
        .init(.resource(uri))
    }

    public static func buildExpression(_ segments: Swift.String) -> HTTP.Segments {
        .init(segments)
    }
}
