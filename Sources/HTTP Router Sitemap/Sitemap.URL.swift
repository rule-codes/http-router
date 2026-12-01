#if Sitemap
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import RFC_3986
    public import RFC_9110
    public import Sitemap_Language_Alternates

    extension Sitemap.URL {

        public init<Router: Coding>(
            _ entry: HTTP.Sitemap.Entry<Router.Output>,
            router: Router,
            base: IETF.RFC.`3986`.URI
        ) throws(HTTP.Sitemap.Error)
        where
            Router.Buffer == HTTP.Router.Request,
            Router.Failure == HTTP.Router.Error
        {
            var alternates: [BCP47.Tag: Sitemap.Location] = [:]
            for (language, route) in entry.alternates {
                alternates[language] = try Sitemap.Location(route, router: router, base: base)
            }
            var fallback: Sitemap.Location?
            if let route = entry.default {
                fallback = try Sitemap.Location(route, router: router, base: base)
            }
            self.init(
                try Sitemap.Location(entry.route, router: router, base: base),
                modified: entry.modified,
                alternates: alternates,
                default: fallback
            )
        }
    }
#endif
