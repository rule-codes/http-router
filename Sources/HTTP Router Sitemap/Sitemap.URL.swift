#if Sitemap
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Sitemap_Language_Alternates

    extension Sitemap::Sitemap.URL {

        public init<Router: Coding>(
            _ entry: HTTP.Sitemap.Entry<Router.Output>,
            router: Router,
            base: IETF.RFC.`3986`.URI
        ) throws(HTTP.Sitemap.Error)
        where
            Router.Buffer == HTTP.Router.Request,
            Router.Failure == HTTP.Router.Error
        {
            var alternates: [IETF.BCP.`47`.Tag: Sitemap::Sitemap.Location] = [:]
            for (language, route) in entry.alternates {
                alternates[language] = try Sitemap::Sitemap.Location(route, router: router, base: base)
            }
            var fallback: Sitemap::Sitemap.Location?
            if let route = entry.default {
                fallback = try Sitemap::Sitemap.Location(route, router: router, base: base)
            }
            self.init(
                try Sitemap::Sitemap.Location(entry.route, router: router, base: base),
                modified: entry.modified,
                alternates: alternates,
                default: fallback
            )
        }
    }
#endif
