import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Target.Host Tests` {

    static func written(_ target: String, route: [String]) throws -> HTTP.Router.Request {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target(target))
        for value in route { request.headers.append(HTTP.Field(name: .init(unchecked: "x-route"), value: .init(unchecked: value))) }
        try HTTP.Target.Host("{x-route}.other.{region}.example.com", from: "api.{region}.example.com").serialize((), into: &request)
        return request
    }

    @Test
    func `the target names the host and the host it is taken from, and leaves their shared names open`() throws {
        let printed = "//api.%7Bregion%7D.example.com@abc-1.other.%7Bregion%7D.example.com/jobs?a=b"
        #expect(try Self.written("/jobs?a=b", route: ["abc-1"]).target == .resource(try IETF.RFC.`3986`.URI(printed)))
    }

    @Test
    func `a shared name that begins the host it is taken from stays open`() throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/jobs"))
        try HTTP.Target.Host("jobs.{region}.example.com", from: "{region}.example.com").serialize((), into: &request)
        let printed = "//%7Bregion%7D.example.com@jobs.%7Bregion%7D.example.com/jobs"
        #expect(request.target == .resource(try IETF.RFC.`3986`.URI(printed)))
    }

    @Test(arguments: [[], [""], ["evil.example/"], ["a.b"], ["a@b"], ["%7Bregion%7D"], ["a", "b"]])
    func `a value that is no single label of a host is refused`(route: [String]) {
        #expect(throws: HTTP.Router.Error.unprintable) { try Self.written("/jobs", route: route) }
    }

    @Test
    func `the host takes nothing from a request it reads`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/jobs"))

        try HTTP.Target.Host("jobs.example.com", from: "example.com").parse(&request)

        #expect(request.target.reference == "/jobs")
    }
}
