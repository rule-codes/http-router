import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Target.Address Tests` {

    @Test
    func `an address of the web is read whole, and leaves the root`() throws {
        let address = try IETF.RFC.`3986`.URI("https://example.com/a?b=c")
        var request = asking(.resource(address))
        #expect(try HTTP.Target.Address().parse(&request) == address)
        #expect(request.target.reference == "/")
        var other = asking(.resource(try IETF.RFC.`3986`.URI("ftp://example.com/a")))
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Target.Address().parse(&other) }
    }
}
