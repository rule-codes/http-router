import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments Tests` {

    @Test
    func `no segments leave a target as it is`() throws {
        var request = asking(.asterisk)
        try HTTP.Segments("").serialize((), into: &request)
        #expect(request.target == .asterisk)
    }

    @Test(arguments: [("", []), ("/", []), ("a", ["a"]), ("/a//b/", ["a", "b"]), ("a/b/c", ["a", "b", "c"])])
    func `a text is taken apart at its slashes, without empty parts`(text: String, values: [String]) {
        #expect(HTTP.Segments(text).values == values)
    }
}
