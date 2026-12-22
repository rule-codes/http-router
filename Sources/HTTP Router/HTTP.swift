import Byte
public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
public import Operation
import Parser
import Serializer

extension HTTP {

    public static func moved<Domain: HTTP.Routable>(
        _: Domain.Type,
        _ request: HTTP.Router.Request,
        to route: borrowing Domain.Router.Output
    ) -> HTTP.Target?
    where Domain.Router.Output: ~Copyable {
        guard let asked = request.target.remaining else { return nil }
        let printed: HTTP.Router.Request
        do throws(HTTP.Router.Error) {
            printed = try HTTP.request(Domain.self, for: route)
        } catch {
            return nil
        }
        guard let canonical = printed.target.remaining, canonical.path != asked.path else { return nil }
        return .origin(path: canonical.path, query: asked.query)
    }
}

extension HTTP {

    public static func request<Domain: HTTP.Routable>(
        _: Domain.Type,
        for route: borrowing Domain.Router.Output
    ) throws(HTTP.Router.Error) -> HTTP.Router.Request
    where Domain.Router.Output: ~Copyable {
        try HTTP.Router.lending(
            Domain.self,
            { Domain.router },
            to: {
                (router: borrowing Domain.Router) throws(HTTP.Router.Error) -> HTTP.Router.Request in
                try HTTP.request(router, for: route)
            }
        )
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
        try HTTP.Router.lending(
            Domain.self,
            { Domain.router },
            to: {
                (router: borrowing Domain.Router) throws(HTTP.Router.Error) -> Domain.Router.Output in
                try HTTP.route(router, request)
            }
        )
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
        let route = try HTTP.Router.reading(&input) { (input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Router.Output in
            try router.parse(&input)
        }
        guard input.content == nil, input.target.remaining?.path.isEmpty ?? true else {
            throw .malformed
        }
        return route
    }

    public static func route<Index: Operation.Symbol, Body: Coding>(
        @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> _ body: () -> Body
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
