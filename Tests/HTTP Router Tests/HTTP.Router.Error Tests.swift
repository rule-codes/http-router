import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Router.Error Tests` {

    static func refused(_ name: String) -> HTTP.Router.Error { .refused(.init(.query(name), expected: "Int")) }

    @Test
    func `an earlier refusal stands before a later absence, and never before another failure`() {
        #expect(HTTP.Router.Error.mismatch.after(Self.refused("a")) == Self.refused("a"))
        #expect(Self.refused("b").after(Self.refused("a")) == Self.refused("a"))
        #expect(HTTP.Router.Error.malformed.after(Self.refused("a")) == .malformed)
        #expect(HTTP.Router.Error.unprintable.after(Self.refused("a")) == .unprintable)
        #expect(Self.refused("b").after(.mismatch) == Self.refused("b"))
    }

    @Test
    func `refusals are told apart by place, expectation and reason`() {
        let refusals = [
            HTTP.Router.Refusal(.path(1), expected: "Int"),
            HTTP.Router.Refusal(.path(2), expected: "Int"),
            HTTP.Router.Refusal(.path(1), expected: "UInt"),
            HTTP.Router.Refusal(.path(1), expected: "Int", reason: "too large"),
        ]
        #expect(Set(refusals + refusals).count == refusals.count)
        #expect(refusals.map(\.description).last == "path part 1: expected Int (too large)")
        #expect(HTTP.Router.Refusal(.header("Accept"), expected: "Int").description == "header Accept: expected Int")
    }

    @Test
    func `a refused path part is the first one where the request has no path`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/a/b"))
        do throws(HTTP.Router.Error) {
            _ = try HTTP.Segments.Address<Int>().parse(&request)
            Issue.record("a/b is no number")
        } catch {
            let bare = HTTP.Router.Request(method: .get, target: .asterisk)
            #expect(error.placed(in: bare) == .refused(.init(.path(1), expected: "Int")))
        }
    }
}
