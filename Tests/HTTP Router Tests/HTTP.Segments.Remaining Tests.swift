import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `HTTP.Segments.Remaining Tests` {

    @Test
    func `what is left of a target without a path is nothing to read`() throws {
        var request = asking(.asterisk)
        try HTTP.Segments.Remaining().parse(&request)
        #expect(request.target == .asterisk)
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Target.Value().parse(&request) }
        #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Target.Address().parse(&request) }
    }
}
