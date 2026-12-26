import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Target.Prefix Tests` {

    static func written(_ template: String, _ target: String, accounts: [String] = []) throws -> HTTP.Router.Request {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target(target))
        for account in accounts { request.headers.append(HTTP.Field(name: .init(unchecked: "X-Account"), value: .init(unchecked: account))) }
        try HTTP.Target.Prefix(template).serialize((), into: &request)
        return request
    }

    @Test(arguments: [
        (template: "stream-", target: "/events?from=a%20b", printed: "//stream-/events?from=a%20b"),
        (template: "stream-", target: "/", printed: "//stream-/"),
        (template: "{x-account}.", target: "/jobs", printed: "//123-a./jobs"),
        (template: "a.{X-Account}-b.", target: "/jobs", printed: "//a.123-a-b./jobs"),
    ])
    func `the target is a reference to the beginning of a host`(template: String, target: String, printed: String) throws {
        #expect(try Self.written(template, target, accounts: ["123-a"]).target == .resource(try IETF.RFC.`3986`.URI(printed)))
    }

    @Test(arguments: [[], [""], ["evil.example/"], ["a.b"], ["a@b"], ["-a"], ["a-"], ["é"], ["a", "b"], [String(repeating: "a", count: 64)]])
    func `a value that is no single label of a host is refused`(accounts: [String]) {
        #expect(throws: HTTP.Router.Error.unprintable) { try Self.written("{x-account}.", "/jobs", accounts: accounts) }
    }

    @Test
    func `a request is read by its path, with the prefix and without it`() throws {
        for target in [try Self.written("stream-", "/events").target, try HTTP.Target("/events")] {
            var request = HTTP.Router.Request(method: .get, target: target)
            try HTTP.Target.Prefix("stream-").parse(&request)
            #expect(request.target.path?.description == "/events")
        }
    }
}
