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
}
