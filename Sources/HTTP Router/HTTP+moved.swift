public import HTTP
public import RFC_9110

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
