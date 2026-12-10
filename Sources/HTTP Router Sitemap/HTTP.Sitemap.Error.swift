#if Sitemaps_Sitemap
    public import HTTP
    public import HTTP_Router
    public import Sitemaps_Sitemap

    extension HTTP.Sitemap {

        public enum Error: Swift.Error, Sendable, Equatable {

            case route(HTTP.Router.Error)

            case location(Sitemaps.Sitemap.Location.Error)

            case limit(Sitemaps.Sitemap.Limit.Error)
        }
    }
#endif
