import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Value Tests` {

    @Test
    func `the segments that remain are read as values and the path is left empty`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/branches/feature/a%20b?page=2"))
        try HTTP.Segment("branches").parse(&request)
        #expect(try HTTP.Segments.Value<String>().parse(&request) == ["feature", "a b"])
        #expect(request.target.reference == "/?page=2")
    }

    @Test
    func `segment values print one segment each and read back the same values`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/keys"))
        let segments = HTTP.Segments.Value<String>(allowing: .unreserved)
        try segments.serialize(["a b", "c:d"], into: &request)
        #expect(request.target.reference == "/keys/a%20b/c%3Ad")

        try HTTP.Segment("keys").parse(&request)
        #expect(try segments.parse(&request) == ["a b", "c:d"])
    }

    @Test
    func `no segment left is a mismatch and no value is unprintable`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/keys"))
        try HTTP.Segment("keys").parse(&request)
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Segments.Value<String>().parse(&request) }
        #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Segments.Value<String>().serialize([], into: &request) }
    }

    struct Shelf: Coding {
        typealias Input = HTTP.Router.Request

        typealias Output = [String]

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>

        var body: some HTTP.Router.`Protocol`<[String]> {
            Coder.Witness(HTTP.Router.Request.self, HTTP.Router.Request.self) {
                "shelves/books"
                HTTP.Segments.Value<String>()
            }
        }
    }

    @Test
    func `a body names fixed segments as text and reads back what it prints`() throws {
        var request = HTTP.Router.Request(method: .get, target: .asterisk)
        try Shelf().serialize(["poetry", "dutch"], into: &request)
        #expect(request.target.reference == "/shelves/books/poetry/dutch")
        #expect(try Shelf().parse(&request) == ["poetry", "dutch"])
    }
}

extension `HTTP.Segments.Value Tests` {

    @Test
    func `values of a path are refused at the part that does not fit`() throws {
        var request = asking(try HTTP.Target("/1/2/x/4"))
        do throws(HTTP.Router.Error) {
            _ = try HTTP.Segments.Value<Int>().parse(&request)
            Issue.record("x is no number")
        } catch {
            #expect(error.placed(in: request) == .refused(.init(.path(3), expected: "Int")))
        }
    }
}
