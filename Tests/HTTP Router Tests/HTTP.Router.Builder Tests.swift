import Coder
import HTTP
import HTTP_Router
import IETF_RFC_3986
import IETF_RFC_9110
import Parser
import Serializer
import Testing

@Suite
struct `HTTP.Router.Builder Tests` {

    typealias Marked = `HTTP.Router.Heads Tests`.Marked

    @HTTP.Router.Builder<String>
    static func router() throws -> some HTTP.Router.`Protocol`<String> {
        try Marked(.get, "/r0")
        try Marked(.get, "/r1")
        try Marked(.get, "/r2")
        try Marked(.get, "/r3")
        try Marked(.get, "/r4")
        try Marked(.get, "/r5")
        try Marked(.get, "/r6")
        try Marked(.get, "/r7")
        try Marked(.get, "/r8")
        try Marked(.get, "/r9")
        try Marked(.get, "/r10")
        try Marked(.get, "/r11")
        try Marked(.get, "/r12")
        try Marked(.get, "/r13")
        try Marked(.get, "/r14")
        try Marked(.get, "/r15")
        try Marked(.get, "/r16")
        try Marked(.get, "/r17")
        try Marked(.get, "/r18")
        try Marked(.get, "/r19")
        try Marked(.get, "/r20")
        try Marked(.get, "/r21")
        try Marked(.get, "/r22")
        try Marked(.get, "/r23")
        try Marked(.get, "/r24")
        try Marked(.get, "/r25")
        try Marked(.get, "/r26")
        try Marked(.get, "/r27")
        try Marked(.get, "/r28")
        try Marked(.get, "/r29")
        try Marked(.get, "/r30")
        try Marked(.get, "/r31")
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/438"))
    func `a router of 32 routes is built, copied and matched within one second`() throws {
        let clock = ContinuousClock()
        let start = clock.now
        let routers = [try Self.router()]
        let copies = routers + routers + routers
        #expect(try HTTP.route(copies[1], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r31"))) == "GET /r31")
        #expect(try HTTP.route(copies[2], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r0"))) == "GET /r0")
        #expect(try HTTP.route(copies[0], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r17"))) == "GET /r17")
        #expect(throws: HTTP.Router.Error.mismatch) {
            try HTTP.route(copies[0], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r32")))
        }
        #expect(clock.now - start < .seconds(1))
    }

    @Test
    func `a URI in a route is the exact target of that URI`() throws {
        let uri = try IETF.RFC.`3986`.URI("https://example.com/docs")
        var request = HTTP.Router.Request.blank

        try Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>.buildExpression(uri).serialize((), into: &request)

        #expect(request.target == .resource(uri))
    }
}
