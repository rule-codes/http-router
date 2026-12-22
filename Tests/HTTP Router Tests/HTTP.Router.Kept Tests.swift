import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Synchronization
import Testing

@Suite
struct `HTTP.Router.Kept Tests` {

    enum Declared: HTTP.Routable {
        static let builds = Atomic<Int>(0)

        static var router: some HTTP.Router.`Protocol`<[String]> {
            builds.add(1, ordering: .relaxed)
            return Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "declared"
                HTTP.Segments.Value<String>()
            }
        }
    }

    struct Bodied: Coding {
        static let builds = Atomic<Int>(0)

        typealias Input = HTTP.Router.Request
        typealias Output = [String]
        typealias Buffer = HTTP.Router.Request
        typealias Failure = HTTP.Router.Error

        var body: some HTTP.Router.`Protocol`<[String]> {
            Self.builds.add(1, ordering: .relaxed)
            return Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "bodied"
                HTTP.Segments.Value<String>()
            }
        }
    }

    @Test
    func `a domain's router is built once for every call made through the domain`() throws {
        for _ in 0..<3 {
            let request = try HTTP.request(Declared.self, for: ["a"])
            #expect(request.target.reference == "/declared/a")
            #expect(try HTTP.route(Declared.self, request) == ["a"])
        }
        #expect(Declared.builds.load(ordering: .relaxed) == 1)
    }

    @Test
    func `the body of a router of no size is built once`() throws {
        for _ in 0..<3 {
            var request = HTTP.Router.Request(method: .get, target: .asterisk)
            try Bodied().serialize(["b"], into: &request)
            #expect(request.target.reference == "/bodied/b")
            #expect(try Bodied().parse(&request) == ["b"])
        }
        #expect(Bodied.builds.load(ordering: .relaxed) == 1)
    }
}
