import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Reserved Tests` {

    static func sent<C: Coding>(_ coder: C, _ value: borrowing C.Output) throws -> HTTP.Router.Request
    where C.Input == HTTP.Router.Request, C.Buffer == HTTP.Router.Request, C.Failure == HTTP.Router.Error {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/v1"))
        try coder.serialize(value, into: &request)
        return request
    }
}

extension `HTTP.Segments.Reserved Tests` {

    @Test
    func `an ordinary segment encodes a slash, and reads it back`() throws {
        let request = try Self.sent(HTTP.Segment.Value<String>(), "projects/p")
        var input = request
        try HTTP.Segment("v1").parse(&input)

        #expect("\(request.target)".contains("projects%2Fp"))
        #expect(try HTTP.Segment.Value<String>().parse(&input) == "projects/p")
    }

    @Test
    func `a reserved value keeps its slashes and reads back, before what follows`() throws {
        let coder = HTTP.Segments.Reserved<String>(following: 1, ending: ":publish")
        var request = try Self.sent(coder, "projects/p/topics/t")

        #expect("\(request.target)".contains("/v1/projects/p/topics/t:publish"))
        try HTTP.Segment("subscriptions").serialize((), into: &request)
        var input = request
        input.target = try HTTP.Target("/projects/p/topics/t:publish/subscriptions")
        #expect(try coder.parse(&input) == "projects/p/topics/t")
    }

    @Test(arguments: ["a b/100%/c", "https://example.com/hook"])
    func `what may not stand in a path is encoded, and read back`(value: String) throws {
        let coder = HTTP.Segments.Reserved<String>()
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/v2"))
        try coder.serialize(value, into: &request)
        var input = request
        try HTTP.Segment("v2").parse(&input)

        #expect(!"\(request.target)".contains("%2F"))
        #expect(try coder.parse(&input) == value)
    }

    @Test(arguments: ["", "..", ".", "heads/../../../other", "a/./b"])
    func `a value that leads out of its place is not printed`(value: String) {
        #expect(throws: HTTP.Router.Error.unprintable) { try Self.sent(HTTP.Segments.Reserved<String>(), value) }
    }

    @Test
    func `an empty value or dots alone are not printed as a segment, and dots within a name are`() throws {
        #expect(throws: HTTP.Router.Error.unprintable) { try Self.sent(HTTP.Segment.Value<String>(), "..") }
        #expect(throws: HTTP.Router.Error.unprintable) { try Self.sent(HTTP.Segment.Value<String>(), "") }
        #expect("\(try Self.sent(HTTP.Segment.Value<String>(), "..a").target)".contains("/v1/..a"))
    }
}

extension `HTTP.Segments.Reserved Tests` {

    @Test
    func `a reserved value needs a part before what follows, its ending, and a value that fits`() throws {
        var short = asking(try HTTP.Target("/a"))
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Segments.Reserved<String>(following: 1).parse(&short) }
        var request = asking(try HTTP.Target("/a/b.xml/c"))
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Segments.Reserved<String>(following: 1, ending: ".json").parse(&request) }
        do throws(HTTP.Router.Error) {
            _ = try HTTP.Segments.Reserved<Int>(following: 1).parse(&request)
            Issue.record("a/b.xml is no number")
        } catch {
            #expect(error.placed(in: request) == .refused(.init(.path(1), expected: "Int")))
        }
        #expect(try HTTP.Segments.Reserved<String>(following: 1, ending: ".xml").parse(&request) == "a/b")
        #expect(request.target.reference == "/c")
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Segments.Reserved<String>(following: .max).parse(&request) }
    }
}
