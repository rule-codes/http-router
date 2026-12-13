#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Sitemap
    import IETF_RFC_3986
    import Sitemaps_Sitemap
    import Sitemaps_Sitemap_Language_Alternates
    import Testing

    private enum Fixture {
        static let base: IETF.RFC.`3986`.URI = IETF.RFC.`3986`.URI(unchecked: "https://example.com")

        static let router = HTTP.Segment.Value<Swift.String>()

        static let entry = HTTP.Sitemap.Entry("a")
    }

    extension Allocations {
        @Test
        func `sitemap entries`() {
            Self.record("HTTP.Sitemap.Entry.init(_:modified:alternates:default:)", expected: 0) {
                Benchmark.consume(HTTP.Sitemap.Entry("a"))
            }
            Self.record("Sitemaps.Sitemap.Location.init(_:router:base:)", expected: 29) {
                do {
                    Benchmark.consume(try Sitemaps.Sitemap.Location("a", router: Fixture.router, base: Fixture.base))
                } catch {}
            }
            Self.record("Sitemaps.Sitemap.URL.init(_:router:base:)", expected: 29) {
                do {
                    Benchmark.consume(try Sitemaps.Sitemap.URL(Fixture.entry, router: Fixture.router, base: Fixture.base))
                } catch {}
            }
            Self.record("Sitemaps.Sitemap.URLSet.init(_:router:base:)", expected: 41) {
                do {
                    Benchmark.consume(try Sitemaps.Sitemap.URLSet([Fixture.entry], router: Fixture.router, base: Fixture.base))
                } catch {}
            }
        }
    }
#endif
