#if Interface
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Tagged
    import Testing

    @Suite
    struct `HTTP.moved Tests` {
        static func asked(_ reference: String) -> HTTP.Router.Request {
            var request = HTTP.Router.Request.blank
            request.target = HTTP.Target(unchecked: reference)
            return request
        }

        @Test
        func `a request for another path moves to the canonical path and keeps its query`() {
            #expect(HTTP.moved(Fixture.self, Self.asked("/old?a=1"), to: .echo(Word("word"))) == HTTP.Target(unchecked: "/echo?a=1"))
            #expect(HTTP.moved(Fixture.self, Self.asked("/old"), to: .echo(Word("word"))) == HTTP.Target(unchecked: "/echo"))
        }

        @Test
        func `a request whose target has no path does not move`() {
            var request = HTTP.Router.Request.blank
            request.target = .asterisk

            #expect(HTTP.moved(Fixture.self, request, to: .echo(Word("word"))) == nil)
        }

        @Test
        func `a request for the canonical path does not move`() {
            #expect(HTTP.moved(Fixture.self, Self.asked("/echo?a=1"), to: .echo(Word("word"))) == nil)
        }
    }
#endif
