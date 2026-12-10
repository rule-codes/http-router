#if Sitemaps_Sitemap
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Sitemaps_Sitemap

    extension Sitemaps.Sitemap.Location {

        public init<Router: Coding>(
            _ route: borrowing Router.Output,
            router: Router,
            base: IETF.RFC.`3986`.URI
        ) throws(HTTP.Sitemap.Error)
        where
            Router.Buffer == HTTP.Router.Request,
            Router.Output: ~Copyable & Escapable,
            Router.Failure == HTTP.Router.Error
        {
            let request: HTTP.Router.Request
            do throws(HTTP.Router.Error) {
                request = try HTTP.request(router, for: route)
            } catch {
                throw .route(error)
            }
            guard case .origin = request.target, let target = request.target.reference else {
                throw .route(.unprintable)
            }
            do throws(Sitemap.Location.Error) {
                try self.init(target == "/" ? base.value : base.value + target)
            } catch {
                throw .location(error)
            }
        }
    }
#endif
