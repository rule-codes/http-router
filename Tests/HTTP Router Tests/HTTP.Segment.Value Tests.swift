import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segment.Value Tests` {

    @Test
    func `a segment value escapes every byte outside the set it allows and reads back the same value`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/videos"))
        let segment = HTTP.Segment.Value<String>(allowing: .unreserved)
        try segment.serialize("urn:li:video:C5", into: &request)
        #expect(request.target.reference == "/videos/urn%3Ali%3Avideo%3AC5")

        try HTTP.Segment("videos").parse(&request)
        #expect(try segment.parse(&request) == "urn:li:video:C5")
    }

    @Test
    func `a segment value allows the bytes of a path segment unless told otherwise`() throws {
        var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/videos"))
        try HTTP.Segment.Value<String>().serialize("urn:li:video:C5", into: &request)
        #expect(request.target.reference == "/videos/urn:li:video:C5")
    }
}
