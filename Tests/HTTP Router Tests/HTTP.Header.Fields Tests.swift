import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Header.Fields Tests` {

    @Test
    func `a field whose name is no name without its prefix, or with it, is refused`() throws {
        var request = try posting()
        request.headers.append(HTTP.Field(name: .init(unchecked: "X- a"), value: .init(unchecked: "1")))
        #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "X-").parse(&request) }
        #expect(throws: HTTP.Router.Error.unprintable) {
            try HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "X ")
                .serialize([HTTP.Field(name: .accept, value: .init(unchecked: "1"))], into: &request)
        }
        #expect(request.headers.count == 1)
    }

    @Test
    func `a field that is named only the prefix stays`() throws {
        var request = try posting()
        request.headers.append(HTTP.Field(name: .init(unchecked: "X-"), value: .init(unchecked: "1")))
        #expect(try HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "X-").parse(&request) == [])
        #expect(request.headers.count == 1)
    }
}
