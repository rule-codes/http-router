import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Interface
import Operation
import Optic
import Testing

@Interface
struct Counts: Counts.Interface {
    protocol Interface {
        func show(_ count: UInt64) async -> Word
        func mine(_ word: Word) async -> Word
        func page(_ size: UInt64) async -> Word
        func token(_ count: UInt64) async -> Word
    }
}

extension Counts: HTTP.Routable {

    static var router: some HTTP.Router.`Protocol`<Call> {
        Optic.Case.Coder(Call.cases.show.prism, Call.cases.show.fold, absent: .mismatch) {
            .get
            HTTP.Segment("counts")
            HTTP.Segment.Value<UInt64>().map(to: { Counts.Show.Input($0) }, from: { $0.count })
        }
        Optic.Case.Coder(Call.cases.mine.prism, Call.cases.mine.fold, absent: .mismatch) {
            .get
            HTTP.Segment("counts")
            HTTP.Segment("mine")
            HTTP.Segment.Value<Word>().map(to: { Counts.Mine.Input($0) }, from: { $0.word })
        }
        Optic.Case.Coder(Call.cases.page.prism, Call.cases.page.fold, absent: .mismatch) {
            .get
            HTTP.Segment("pages")
            HTTP.Query.Field<UInt64>("size").map(to: { Counts.Page.Input($0) }, from: { $0.size })
        }
        Optic.Case.Coder(Call.cases.token.prism, Call.cases.token.fold, absent: .mismatch) {
            .get
            HTTP.Segment("tokens")
            HTTP.Header.Field<HTTP.Router.Request, UInt64>(.authorization)
                .map(to: { Counts.Token.Input($0) }, from: { $0.count })
        }
    }
}

@Suite
struct `HTTP.Router.Refusal Tests` {

    static let tooLarge = "18446744073709551616"

    static func request(_ target: String, authorization: String? = nil) throws -> HTTP.Router.Request {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target(target))
        if let authorization {
            request.headers.append(HTTP.Field(name: .authorization, value: try HTTP.Field.Value(authorization)))
        }
        return request
    }

    static func refused(_ place: HTTP.Router.Refusal.Place) -> HTTP.Router.Error {
        .refused(.init(place, expected: "UInt64"))
    }

    @Test
    func `a path part that does not fit is refused by its place`() {
        #expect(throws: Self.refused(.path(2))) {
            try HTTP.route(Counts.self, Self.request("/counts/\(Self.tooLarge)"))
        }
    }

    @Test
    func `a query value that does not fit is refused by its name`() {
        #expect(throws: Self.refused(.query("size"))) {
            try HTTP.route(Counts.self, Self.request("/pages?size=\(Self.tooLarge)"))
        }
    }

    @Test
    func `a header value that does not fit is refused by its name and not printed`() throws {
        let request = try Self.request("/tokens", authorization: "hunter2")
        #expect(throws: Self.refused(.header("Authorization"))) {
            try HTTP.route(Counts.self, request)
        }
        do throws(HTTP.Router.Error) {
            _ = try HTTP.route(Counts.self, request)
        } catch {
            #expect(!"\(error)".contains("hunter2"))
        }
    }

    @Test
    func `a request that no route matches stays a plain mismatch`() {
        #expect(throws: HTTP.Router.Error.mismatch) {
            try HTTP.route(Counts.self, Self.request("/others/\(Self.tooLarge)"))
        }
    }

    @Test
    func `a later route still reads what an earlier route refused`() throws {
        let call = try HTTP.route(Counts.self, Self.request("/counts/mine/x"))
        guard case .mine = call else {
            Issue.record("expected mine, got \(call)")
            return
        }
    }

    @Test
    func `a refusal describes its place and what was expected`() {
        let refusal = HTTP.Router.Refusal(.query("size"), expected: "UInt64")
        #expect(refusal.description == "query size: expected UInt64")
    }

    @Test(arguments: [Int.min, -1, 0, 3, .max])
    func `a refusal keeps the path part that a caller states`(part: Int) throws {
        var request = try Self.request("/a/b")
        do throws(HTTP.Router.Error) {
            _ = try HTTP.Segments.Address<UInt64>().parse(&request)
            Issue.record("a/b is no number")
        } catch {
            guard case .refused(var refusal) = error else { throw error }
            refusal.place = .path(part)
            #expect(HTTP.Router.Error.refused(refusal).placed(in: request) == Self.refused(.path(part)))
        }
    }

    @Test
    func `equal refusals are one member of a set`() {
        let refusal = HTTP.Router.Refusal(.query("q"), expected: "Int", reason: "missing")

        #expect(Set([refusal, refusal]) == [refusal])
    }
}
