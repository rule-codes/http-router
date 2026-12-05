import Byte
public import Coder
public import HTTP
public import Operation
import Parser
import IETF_RFC_3986
public import IETF_RFC_9110
import Serializer

extension HTTP {

    /// The address a request moves to when its route prints at another path: the route's canonical path with the
    /// request's own query, or nil when the request already asked for the canonical path. A fragment is dropped.
    public static func moved<Domain: HTTP.Routable>(
        _: Domain.Type,
        _ request: HTTP.Router.Request,
        to route: borrowing Domain.Router.Output
    ) -> String?
    where Domain.Router.Output: ~Copyable {
        guard let asked = request.target.reference else { return nil }
        let printed: HTTP.Router.Request
        do throws(HTTP.Router.Error) {
            printed = try HTTP.request(Domain.self, for: route)
        } catch {
            return nil
        }
        guard let canonical = printed.target.reference else { return nil }
        let path = String(canonical.prefix { $0 != "?" })
        let askedPath = asked.prefix { $0 != "?" && $0 != "#" }
        guard askedPath != path else { return nil }
        let query = asked.drop { $0 != "?" }.prefix { $0 != "#" }
        return path + query
    }
}

extension HTTP {

    public static func request<Domain: HTTP.Routable>(
        _: Domain.Type,
        for route: borrowing Domain.Router.Output
    ) throws(HTTP.Router.Error) -> HTTP.Router.Request
    where Domain.Router.Output: ~Copyable {
        try request(Domain.router, for: route)
    }

    public static func request<Router: Coding>(
        _ router: Router,
        for route: borrowing Router.Output
    ) throws(HTTP.Router.Error) -> HTTP.Router.Request
    where
        Router.Buffer == HTTP.Router.Request,
        Router.Output: ~Copyable & Escapable,
        Router.Failure == HTTP.Router.Error
    {
        var buffer = HTTP.Router.Request.blank
        try router.serialize(route, into: &buffer)
        return buffer
    }
}

extension HTTP {

    public static func route<Domain: HTTP.Routable>(
        _: Domain.Type,
        _ request: HTTP.Router.Request
    ) throws(HTTP.Router.Error) -> Domain.Router.Output
    where Domain.Router.Output: ~Copyable {
        try route(Domain.router, request)
    }

    public static func route<Router: Coding>(
        _ router: Router,
        _ request: HTTP.Router.Request
    ) throws(HTTP.Router.Error) -> Router.Output
    where
        Router.Input == HTTP.Router.Request,
        Router.Output: ~Copyable & Escapable,
        Router.Failure == HTTP.Router.Error
    {
        var input = request
        let route = try router.parse(&input)
        guard input.content == nil, input.target.remaining?.path.isEmpty ?? true else {
            throw .malformed
        }
        return route
    }

    public static func route<Index: Operation.Symbol, Body: Coding>(
        @Coder::Builder<HTTP.Router.Request, HTTP.Router.Request> _ body: () -> Body
    ) -> Operation.Application<Index>.Coder<Body>
    where
        Index.Input: ~Copyable & Escapable,
        Body.Input == HTTP.Router.Request,
        Body.Output == Index.Input,
        Body.Output: ~Copyable & Escapable,
        Body.Buffer == HTTP.Router.Request,
        Body.Failure == HTTP.Router.Error
    {
        .init(body())
    }
}

extension HTTP {

    public static func target<Domain: HTTP.Routable>(
        _: Domain.Type,
        for route: borrowing Domain.Router.Output
    ) throws(HTTP.Router.Error) -> HTTP.Target
    where Domain.Router.Output: ~Copyable {
        try HTTP.request(Domain.self, for: route).target
    }
}
