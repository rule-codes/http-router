import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

extension `HTTP.Query.Field Tests` {

    @Test
    func `a query field without a default is a mismatch where it is absent`() throws {
        var request = try posting("/a?m=1")
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Query.Field<Int>("n").parse(&request) }
        #expect(request.target.reference == "/a?m=1")
    }
}
