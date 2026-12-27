import Byte
import Coder
import HTTP
import HTTP_Router
import IANA_Media_Types
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Header.Field Tests` {

    @Test
    func `a header field is absent, does not fit, or would break the header`() throws {
        let field = HTTP.Header.Field<HTTP.Router.Request, String>(.accept)
        var request = try posting()
        #expect(throws: HTTP.Router.Error.mismatch) { try field.parse(&request) }
        #expect(throws: HTTP.Router.Error.unprintable) { try field.serialize("a\r\nb", into: &request) }
        #expect(request.headers.isEmpty)
        var response = HTTP.Router.Response.blank
        response.headers.append(HTTP.Field(name: .accept, value: .init(unchecked: "x")))
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Header.Field<HTTP.Router.Response, Int>(.accept).parse(&response) }
    }

    @Test
    func `a written field stands in place of the one that was there`() throws {
        var request = try posting()
        for value in ["a", "b"] {
            try HTTP.Header.Field<HTTP.Router.Request, String>(.accept).serialize(value, into: &request)
            try HTTP.Body.Media.Coder().serialize(HTTP.Body.Media(bytes(value), as: .plain), into: &request)
        }
        #expect(request.headers[.accept].map(\.text) == ["b"])
        #expect(request.headers[.contentType].count == 1)
    }
}
