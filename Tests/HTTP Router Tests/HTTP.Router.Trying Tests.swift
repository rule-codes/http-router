import Byte
import Coder
import HTTP
import HTTP_Router
import HTTP_Router_Test_Support
import IETF_RFC_9110
import Optic_Case_Macro
import Parser
import Serializer
import Testing

@Prisms
@Folds
@Cases
enum Rejects: Equatable, Sendable {
    case first(String)
    case second(String)
    case third(String)
}

extension Rejects: HTTP.Routable {

    @HTTP.Router.Builder<Rejects> static var two: some HTTP.Router.`Protocol`<Rejects> {
        Optic.Case.Coder(Rejects.cases.first) {
            HTTP.Segment("first")
            HTTP.Body.Coded(Rejecting())
        }
        Optic.Case.Coder(Rejects.cases.second) {
            HTTP.Segment("second")
            HTTP.Body.Coded(Rejecting())
        }
    }

    static var router: some HTTP.Router.`Protocol`<Rejects> {
        Optic.Case.Coder(Rejects.cases.first) {
            HTTP.Segment("first")
            HTTP.Body.Coded(Rejecting())
        }
        Optic.Case.Coder(Rejects.cases.second) {
            HTTP.Segment("second")
            HTTP.Body.Coded(Rejecting())
        }
        Optic.Case.Coder(Rejects.cases.third) {
            HTTP.Segment("third")
            HTTP.Body.Coded(Rejecting())
        }
    }
}

private struct Started: Coding {

    typealias Input = HTTP.Router.Request
    typealias Output = Void
    typealias Buffer = HTTP.Router.Request
    typealias Failure = HTTP.Router.Error
    typealias Body = Never

    @HTTP.Router.Builder<Void> static var two: some HTTP.Router.`Protocol`<Void> {
        Started()
        Started()
    }

    @HTTP.Router.Builder<Void> static var three: some HTTP.Router.`Protocol`<Void> {
        Started()
        Started()
        Started()
    }

    func parse(_ input: inout Input) throws(Failure) { throw .mismatch }

    func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        try HTTP.Segment("started").serialize((), into: &buffer)
        throw .mismatch
    }
}

@Suite
struct `HTTP.Router.Trying Tests` {

    @Test
    func `the laws of a router, a tried route and a blank message hold`() throws {
        let tried = Coder.Choice.Balanced.Leaf(
            Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "tried"
                HTTP.Segments.Value<String>()
            }
        )
        #expect(try HTTP.Router.Laws.reads(Rejects.self, .first("a")))
        #expect(try HTTP.Router.Laws.tries(tried, ["a"]))
        #expect(HTTP.Router.Laws.blank(HTTP.Router.Request.self))
        #expect(HTTP.Router.Laws.blank(HTTP.Router.Response.self))
    }

    @Test(arguments: ["first", "second", "third"])
    func `a route that matched and cannot read its body ends the search`(name: String) throws {
        let request = try posting("/\(name)", content: "rejected")
        #expect(throws: HTTP.Router.Error.malformed) { try HTTP.route(Rejects.self, request) }
    }

    @Test(arguments: [Rejects.first("rejected"), .second("rejected"), .third("rejected")])
    func `a route that matched and cannot write its body ends the search`(route: Rejects) {
        #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.request(Rejects.self, for: route) }
    }

    @Test(arguments: [Rejects.first("a"), .second("b"), .third("c")])
    func `each of three routes is written and read back`(route: Rejects) throws {
        #expect(try HTTP.route(Rejects.self, HTTP.request(Rejects.self, for: route)) == route)
    }

    @Test(arguments: ["first", "second", "third", "fourth"])
    func `a request that no route matches is left as it was`(name: String) throws {
        var request = try posting("/\(name)")
        #expect(throws: HTTP.Router.Error.mismatch) { try Rejects.router.parse(&request) }
        #expect(request.target.reference == "/\(name)")
    }

    @Test
    func `a pair of routes leaves a request that neither matches as it was`() throws {
        var request = try posting("/second")
        #expect(throws: HTTP.Router.Error.mismatch) { try Rejects.two.parse(&request) }
        #expect(request.target.reference == "/second")
    }

    @Test
    func `a route that no router prints leaves nothing written`() throws {
        var pair = HTTP.Router.Request.blank
        #expect(throws: HTTP.Router.Error.mismatch) { try Started.two.serialize((), into: &pair) }
        #expect(pair == .blank)
        var full = HTTP.Router.Request.blank
        #expect(throws: HTTP.Router.Error.mismatch) { try Started.three.serialize((), into: &full) }
        #expect(full == .blank)
    }
}
