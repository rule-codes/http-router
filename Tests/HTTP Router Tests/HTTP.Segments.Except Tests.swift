import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Except Tests` {

    static func refuses(_ except: HTTP.Segments.Except, _ target: String) throws -> Bool {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target(target))
        do throws(HTTP.Router.Error) {
            try except.parse(&request)
        } catch {
            #expect(error == .mismatch)
            return true
        }
        #expect(try request.target == HTTP.Target(target))
        return false
    }

    @Test
    func `a path of the same words is refused`() throws {
        let except = HTTP.Segments.Except("factors/recovery-codes/verify")
        #expect(try Self.refuses(except, "/factors/recovery-codes/verify"))
        #expect(try Self.refuses(except, "/factors/recovery%2Dcodes/verify"))
        #expect(try !Self.refuses(except, "/factors/other/verify"))
        #expect(try !Self.refuses(except, "/factors/recovery-codes"))
        #expect(try !Self.refuses(except, "/factors/recovery-codes/verify/again"))
    }

    @Test
    func `braces stand for any one segment, with the ending after them`() throws {
        let except = HTTP.Segments.Except("files/all/{}", "files/{}.json")
        #expect(try Self.refuses(except, "/files/all/1"))
        #expect(try Self.refuses(except, "/files/1.json"))
        #expect(try !Self.refuses(except, "/files/1.xml"))
        #expect(try !Self.refuses(except, "/files/some/1"))
    }

    @Test
    func `the exception writes nothing into a request`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/a"))

        try HTTP.Segments.Except("admin").serialize((), into: &request)

        #expect(request.target.reference == "/a")
    }
}

extension `HTTP.Segments.Except Tests` {

    @Test
    func `an exception prints nothing`() throws {
        var request = asking(try HTTP.Target("/a"))
        try HTTP.Segments.Except("b").serialize((), into: &request)
        #expect(request.target.reference == "/a")
    }
}
