import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Synchronization
import Testing

@Suite
struct `HTTP.Router.Shared Tests` {

    enum Counted: HTTP.Routable {
        static let builds = Atomic<Int>(0)

        static var router: some HTTP.Router.`Protocol`<[String]> {
            builds.add(1, ordering: .relaxed)
            return Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "counted"
                HTTP.Segments.Value<String>()
            }
        }
    }

    enum Named: HTTP.Routable {
        static var router: some HTTP.Router.`Protocol`<[String]> {
            Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "named"
                HTTP.Segments.Value<String>()
            }
        }
    }

    @Test
    func `a shared router is built on its first use and once for every call`() throws {
        let router = HTTP.Router.Shared { Counted.router }
        #expect(Counted.builds.load(ordering: .relaxed) == 0)

        for _ in 0..<3 {
            let request = try router.request(for: ["a"])
            #expect(request.target.reference == "/counted/a")
            #expect(try router.call(for: request) == ["a"])
        }
        #expect(Counted.builds.load(ordering: .relaxed) == 1)
    }

    @Test
    func `a shared router still answers after a request it refuses`() throws {
        let router = HTTP.Router.Shared { Named.router }
        let other = try HTTP.Router.Shared {
            "other"
            Named.router
        }.request(for: ["a"])

        #expect(throws: HTTP.Router.Error.self) { try router.call(for: other) }
        #expect(try router.call(for: router.request(for: ["a"])) == ["a"])
    }

    @Test
    func `shared routers of one route type each keep their own router`() throws {
        let plain = HTTP.Router.Shared { Named.router }
        let preview = HTTP.Router.Shared {
            "preview"
            Named.router
        }

        #expect(try plain.target(for: ["a"]).reference == "/named/a")
        #expect(try preview.target(for: ["a"]).reference == "/preview/named/a")
        #expect(try plain.target(for: ["a"]).reference == "/named/a")
    }
}
