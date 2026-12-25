import Byte
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Target.Origin Tests` {

    @Test(arguments: [
        (address: "https://files.example.com", target: "/v1/files?purpose=a%20b", printed: "https://files.example.com/v1/files?purpose=a%20b"),
        (address: "https://files.example.com/", target: "/v1/files", printed: "https://files.example.com/v1/files"),
    ])
    func `the target is printed at the origin`(address: String, target: String, printed: String) throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target(target))
        try HTTP.Target.Origin(address).serialize((), into: &request)
        #expect(request.target == .resource(try IETF.RFC.`3986`.URI(printed)))
    }

    @Test
    func `a request is read by its path alone`() throws {
        var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/v1/files"))
        try HTTP.Target.Origin("https://files.example.com").parse(&request)
        #expect(request.target.reference == "/v1/files")
    }
}
