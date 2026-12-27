import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Query.Pairs Tests` {

    static func request(_ target: String) throws -> HTTP.Router.Request {
        HTTP.Router.Request(method: .get, target: try HTTP.Target(target))
    }

    @Test
    func `a plus in a query reads as a space, as a form sends it`() throws {
        var request = try Self.request("/search?q=get+set+binding")
        #expect(try HTTP.Query.Pairs().parse(&request) == [HTTP.Query.Pair("q", "get set binding")])
    }

    @Test
    func `an escaped plus in a query reads as a plus`() throws {
        var request = try Self.request("/search?q=1%2B1")
        #expect(try HTTP.Query.Pairs().parse(&request) == [HTTP.Query.Pair("q", "1+1")])
    }

    @Test
    func `a plus in a value prints escaped, and a space as an escaped space`() throws {
        var request = try Self.request("/search")
        try HTTP.Query.Pairs().serialize([HTTP.Query.Pair("q", "\"$0 + 1\"")], into: &request)
        #expect(request.target.reference == "/search?q=%22$0%20%2B%201%22")
        #expect(try HTTP.Query.Pairs().parse(&request) == [HTTP.Query.Pair("q", "\"$0 + 1\"")])
    }

    @Test
    func `a field reads a plus as a space and prints a plus escaped`() throws {
        var request = try Self.request("/search?q=a+b")
        #expect(try HTTP.Query.Field<String>("q").parse(&request) == "a b")
        var printed = try Self.request("/search")
        try HTTP.Query.Field<String>("q").serialize("a+b", into: &printed)
        #expect(printed.target.reference == "/search?q=a%2Bb")
    }

    @Test
    func `a key without a value reads as an empty value`() throws {
        var request = try Self.request("/search?flag")
        #expect(try HTTP.Query.Pairs().parse(&request) == [HTTP.Query.Pair("flag", "")])
    }

    @Test
    func `pairs print after what the query already holds`() throws {
        var request = try Self.request("/search?a=1")
        try HTTP.Query.Pairs().serialize([HTTP.Query.Pair("b", "2")], into: &request)
        try HTTP.Query.Field<String>("c").serialize("3", into: &request)
        try HTTP.Query.Pair("d", "4").serialize((), into: &request)
        #expect(request.target.reference == "/search?a=1&b=2&c=3&d=4")
    }

    @Test
    func `each added name and value is encoded, and the held query stays as it is`() throws {
        var request = try Self.request("/search?a=%31&flag")
        try HTTP.Query.Pairs().serialize([HTTP.Query.Pair("b&c", "2=3"), HTTP.Query.Pair("d", "")], into: &request)
        #expect(request.target.reference == "/search?a=%31&flag&b%26c=2%3D3&d=")
    }
}

extension `HTTP.Query.Pairs Tests` {

    @Test
    func `pairs of one name leave the others, and take no other name to print`() throws {
        let pairs = HTTP.Query.Pairs(named: "a")
        var request = try posting("/?a=1&b=%32&a%5Bx%5D=3&ab=4")
        #expect(try pairs.parse(&request) == [HTTP.Query.Pair("a", "1"), HTTP.Query.Pair("a[x]", "3")])
        #expect(request.target.reference == "/?b=%32&ab=4")
        #expect(throws: HTTP.Router.Error.unprintable) { try pairs.serialize([HTTP.Query.Pair("b", "1")], into: &request) }
    }
}
