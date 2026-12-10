#if Sitemaps_Sitemap
    public import HTTP
    public import Sitemaps_Sitemap_Language_Alternates

    extension HTTP.Sitemap {

        public struct Entry<Route> {

            public var route: Route

            public var modified: Sitemaps.Sitemap.Datetime?

            public var alternates: [IETF.BCP.`47`.Tag: Route]

            public var `default`: Route?

            public init(
                _ route: Route,
                modified: Sitemaps.Sitemap.Datetime? = nil,
                alternates: [IETF.BCP.`47`.Tag: Route] = [:],
                default: Route? = nil
            ) {
                self.route = route
                self.modified = modified
                self.alternates = alternates
                self.default = `default`
            }
        }
    }

    extension HTTP.Sitemap.Entry: Sendable where Route: Sendable {}

    extension HTTP.Sitemap.Entry: Equatable where Route: Equatable {}

    extension HTTP.Sitemap.Entry: Hashable where Route: Hashable {}
#endif
