#if Sitemap
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import RFC_3986
    public import RFC_9110
    public import Sitemap_Language_Alternates

    extension Sitemap.URLSet {

        public init<Router: Coding>(
            _ entries: some Swift.Sequence<HTTP.Sitemap.Entry<Router.Output>>,
            router: Router,
            base: IETF.RFC.`3986`.URI
        ) throws(HTTP.Sitemap.Error)
        where
            Router.Buffer == HTTP.Router.Request,
            Router.Failure == HTTP.Router.Error
        {
            var urls: [Sitemap.URL] = []
            for entry in entries {
                urls.append(try Sitemap.URL(entry, router: router, base: base))
            }
            do throws(Sitemap.Limit.Error) {
                try self.init(urls)
            } catch {
                throw .limit(error)
            }
        }
    }
#endif
