import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Optic_Case_Macro
import Testing

@Prisms
@Folds
@Cases
enum Shelf: Equatable, Sendable {
    case home
    case book(Swift.String, Swift.Int)
    case search(Swift.String?)
    case archive
}

extension Shelf: HTTP.Routable {

    static var router: some HTTP.Router.`Protocol`<Shelf> {
        Optic.Case.Coder(Shelf.cases.home) {
            .get
            HTTP.Segment.End()
        }
        Optic.Case.Coder(Shelf.cases.book) {
            .get
            HTTP.Segment("books")
            HTTP.Segment.Value<Swift.String>()
            HTTP.Segment.End()
            HTTP.Query.Field<Swift.Int>("page", default: 1)
        }
        Optic.Case.Coder(Shelf.cases.search) {
            .post
            HTTP.Segment("search")
            HTTP.Segment.End()
            HTTP.Query.Field<Swift.String>.Optional("q")
        }
        Optic.Case.Coder(Shelf.cases.archive) {
            HTTP.Segment("archive")
            HTTP.Segments.Remaining()
        }
    }
}

@Prisms
@Folds
@Cases
enum Atlas: Equatable, Sendable {
    case three(Swift.Int, Swift.Int, Swift.Int)
    case four(Swift.Int, Swift.Int, Swift.Int, Swift.Int)
}

extension Atlas: HTTP.Routable {

    static var router: some HTTP.Router.`Protocol`<Atlas> {
        Optic.Case.Coder(Atlas.cases.three) {
            .get
            HTTP.Segment("three")
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.End()
        }
        Optic.Case.Coder(Atlas.cases.four) {
            .get
            HTTP.Segment("four")
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.Value<Swift.Int>()
            HTTP.Segment.End()
        }
    }
}

@Suite
struct `Optic.Case.Coder Tests` {

    @Test
    func `a route's cases take mismatch as their absence, so each route reads back what it prints`() throws {
        for (route, target) in [(Shelf.home, "/"), (.book("swift", 1), "/books/swift"), (.book("swift", 4), "/books/swift?page=4"), (.search("tea"), "/search?q=tea")] {
            let request = try HTTP.request(Shelf.self, for: route)
            #expect(try request.target == HTTP.Target(target), "\(route)")
            #expect(try HTTP.route(Shelf.self, request) == route, "\(route)")
        }
    }

    @Test
    func `a request no case carries is a mismatch`() throws {
        let request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/search"), headers: [], content: nil)
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.route(Shelf.self, request) }
    }

    @Test
    func `a GET route reads a HEAD request, and no other route does`() throws {
        let head = HTTP.Router.Request(method: .head, target: try HTTP.Target("/books/swift"), headers: [], content: nil)
        #expect(try HTTP.route(Shelf.self, head) == .book("swift", 1))
        let search = HTTP.Router.Request(method: .head, target: try HTTP.Target("/search?q=tea"), headers: [], content: nil)
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.route(Shelf.self, search) }
    }

    @Test
    func `a route reads every address below its prefix and prints the prefix`() throws {
        for target in ["/archive", "/archive/2024/june"] {
            let request = HTTP.Router.Request(method: .post, target: try HTTP.Target(target), headers: [], content: nil)
            #expect(try HTTP.route(Shelf.self, request) == .archive, "\(target)")
        }
        #expect(try HTTP.request(Shelf.self, for: .archive).target == HTTP.Target("/archive"))
    }

    @Test
    func `a case of three or four values reads back what it prints`() throws {
        for (route, target) in [(Atlas.three(1, 2, 3), "/three/1/2/3"), (.four(1, 2, 3, 4), "/four/1/2/3/4")] {
            let request = try HTTP.request(Atlas.self, for: route)
            #expect(try request.target == HTTP.Target(target), "\(route)")
            #expect(try HTTP.route(Atlas.self, request) == route, "\(route)")
        }
    }
}
