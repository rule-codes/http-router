import Coder
import HTTP
import HTTP_Router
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
        try Marked(.get, "/r32")
        try Marked(.get, "/r33")
        try Marked(.get, "/r34")
        try Marked(.get, "/r35")
        try Marked(.get, "/r36")
        try Marked(.get, "/r37")
        try Marked(.get, "/r38")
        try Marked(.get, "/r39")
        try Marked(.get, "/r40")
        try Marked(.get, "/r41")
        try Marked(.get, "/r42")
        try Marked(.get, "/r43")
        try Marked(.get, "/r44")
        try Marked(.get, "/r45")
        try Marked(.get, "/r46")
        try Marked(.get, "/r47")
        try Marked(.get, "/r48")
        try Marked(.get, "/r49")
        try Marked(.get, "/r50")
        try Marked(.get, "/r51")
        try Marked(.get, "/r52")
        try Marked(.get, "/r53")
        try Marked(.get, "/r54")
        try Marked(.get, "/r55")
        try Marked(.get, "/r56")
        try Marked(.get, "/r57")
        try Marked(.get, "/r58")
        try Marked(.get, "/r59")
        try Marked(.get, "/r60")
        try Marked(.get, "/r61")
        try Marked(.get, "/r62")
        try Marked(.get, "/r63")
    }

    @Test
    func `a router of 64 routes is built, copied and matched within one second`() throws {
        let clock = ContinuousClock()
        let start = clock.now
        let routers = [try Self.router()]
        let copies = routers + routers + routers
        #expect(try HTTP.route(copies[1], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r63"))) == "GET /r63")
        #expect(try HTTP.route(copies[2], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r0"))) == "GET /r0")
        #expect(try HTTP.route(copies[0], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r37"))) == "GET /r37")
        #expect(throws: HTTP.Router.Error.mismatch) {
            try HTTP.route(copies[0], HTTP.Router.Request(method: .get, target: try HTTP.Target("/r64")))
        }
        #expect(clock.now - start < .seconds(1))
    }
}
