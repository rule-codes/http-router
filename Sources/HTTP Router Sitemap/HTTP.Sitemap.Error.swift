#if Sitemap
    public import HTTP
    public import HTTP_Router
    public import Sitemap

    extension HTTP.Sitemap {

        public enum Error: Swift.Error, Sendable, Equatable {

            case route(HTTP.Router.Error)

            case location(Sitemap::Sitemap.Location.Error)

            case limit(Sitemap::Sitemap.Limit.Error)
        }
    }

    extension HTTP.Sitemap.Error: Swift.Hashable {}
#endif
