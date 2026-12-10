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
            #expect(HTTP.moved(Fixture.self, Self.asked("/old?a=1"), to: .echo(Word("word"))) == "/echo?a=1")
            #expect(HTTP.moved(Fixture.self, Self.asked("/old"), to: .echo(Word("word"))) == "/echo")
        }

        @Test
        func `a request for the canonical path does not move`() {
            #expect(HTTP.moved(Fixture.self, Self.asked("/echo?a=1"), to: .echo(Word("word"))) == nil)
        }
    }
#endif
