#if Sitemap
    import HTTP
    import HTTP_Router
    import HTTP_Router_Sitemap
    import IETF_RFC_3986
    import Sitemap_Language_Alternates
    import Testing

    @Suite
    struct `HTTP.Sitemap Tests` {

        static let base: IETF.RFC.`3986`.URI = {
            do throws(IETF.RFC.`3986`.Error) {
                return try IETF.RFC.`3986`.URI("https://example.com")
            } catch {
                fatalError("\(error)")
            }
        }()

        @Test
        func `a route is located at the base followed by its target`() throws {
            let location = try Sitemap::Sitemap.Location(Page.item(language: "nl", name: "lamp"), router: Page.Router(), base: Self.base)
            #expect(location.description == "https://example.com/nl/items/lamp")
        }

        @Test
        func `a route whose target is the root path is located at the base as given`() throws {
            let location = try Sitemap::Sitemap.Location(Page.home(language: nil), router: Page.Router(), base: Self.base)
            #expect(location.description == "https://example.com")
        }

        @Test
        func `a base with a path is followed by the target's segments`() throws {
            let base = try IETF.RFC.`3986`.URI("https://example.com/shop/")
            let location = try Sitemap::Sitemap.Location(Page.item(language: nil, name: "lamp"), router: Page.Router(), base: base)
            #expect(location.description == "https://example.com/shop/items/lamp")
        }

        @Test
        func `a query is kept and escaped when written`() throws {
            let set = try Sitemap::Sitemap.URLSet([HTTP.Sitemap.Entry(Page.search("law"))], router: Page.Router(), base: Self.base)
            #expect(set.urls.map(\.location.description) == ["https://example.com/search?q=law&page=1"])
            #expect(String(decoding: set.bytes, as: UTF8.self).contains("<loc>https://example.com/search?q=law&amp;page=1</loc>"))
        }

        @Test
        func `a route that prints no origin-form target is refused`() {
            #expect(throws: HTTP.Sitemap.Error.route(.unprintable)) {
                try Sitemap::Sitemap.Location(Page.elsewhere, router: Page.Router(), base: Self.base)
            }
        }

        @Test
        func `a route that its router refuses to print is refused with the router's error`() {
            #expect(throws: HTTP.Sitemap.Error.route(.unprintable)) {
                try Sitemap::Sitemap.Location(Page.search("a b"), router: Page.Router(), base: Self.base)
            }
            #expect(throws: HTTP.Sitemap.Error.route(.mismatch)) {
                try Sitemap::Sitemap.Location(Page.unknown, router: Page.Router(), base: Self.base)
            }
        }

        @Test
        func `a location that the protocol does not allow is refused with the protocol's error`() throws {
            let relative = try IETF.RFC.`3986`.URI("/shop")
            #expect(throws: HTTP.Sitemap.Error.location(.relative(relative))) {
                try Sitemap::Sitemap.Location(Page.home(language: nil), router: Page.Router(), base: relative)
            }
        }

        @Test
        func `a base without a trailing slash keeps its last segment`() throws {
            let base = try IETF.RFC.`3986`.URI("https://example.com/shop")
            let location = try Sitemap::Sitemap.Location(Page.item(language: nil, name: "lamp"), router: Page.Router(), base: base)
            #expect(location.description == "https://example.com/shop/items/lamp")
        }

        @Test
        func `no entries are refused with the protocol's limit`() {
            #expect(throws: HTTP.Sitemap.Error.limit(.entries(0))) {
                try Sitemap::Sitemap.URLSet([HTTP.Sitemap.Entry<Page>](), router: Page.Router(), base: Self.base)
            }
        }

        @Test
        func `entries are written in order, each with its date and its alternates as routes of the same router`() throws {
            let modified = try Sitemap::Sitemap.Datetime("2026-11-30")
            let languages: [IETF.BCP.`47`.Tag: Page] = [.nl: .item(language: nil, name: "lamp"), .en: .item(language: "en", name: "lamp")]
            let set = try Sitemap::Sitemap.URLSet(
                [
                    HTTP.Sitemap.Entry(Page.home(language: nil)),
                    HTTP.Sitemap.Entry(
                        Page.item(language: "en", name: "lamp"),
                        modified: modified,
                        alternates: languages,
                        default: .item(language: nil, name: "lamp")
                    ),
                ],
                router: Page.Router(),
                base: Self.base
            )
            #expect(
                String(decoding: set.bytes, as: UTF8.self) == """
                    <?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml"><url><loc>https://example.com</loc></url><url><loc>https://example.com/en/items/lamp</loc><lastmod>2026-11-30</lastmod><xhtml:link rel="alternate" hreflang="en" href="https://example.com/en/items/lamp"/><xhtml:link rel="alternate" hreflang="nl" href="https://example.com/items/lamp"/><xhtml:link rel="alternate" hreflang="x-default" href="https://example.com/items/lamp"/></url></urlset>
                    """
            )
        }
    }
#endif
