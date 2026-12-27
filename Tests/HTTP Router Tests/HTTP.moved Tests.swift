#if Interface
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Tagged
    import Testing

    @Suite
    struct `HTTP.moved Tests` {
        static func asked(_ reference: String) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request.blank
            request.target = try HTTP.Target(reference)
            return request
        }

        @Test
        func `a request for another path moves to the canonical path and keeps its query`() throws {
            #expect(try HTTP.moved(Fixture.self, Self.asked("/old?a=1"), to: .echo(Word("word"))) == HTTP.Target("/echo?a=1"))
            #expect(try HTTP.moved(Fixture.self, Self.asked("/old"), to: .echo(Word("word"))) == HTTP.Target("/echo"))
        }

        @Test
        func `a request whose target has no path does not move`() {
            var request = HTTP.Router.Request.blank
            request.target = .asterisk

            #expect(HTTP.moved(Fixture.self, request, to: .echo(Word("word"))) == nil)
        }

        @Test
        func `a request for the canonical path does not move`() throws {
            #expect(try HTTP.moved(Fixture.self, Self.asked("/echo?a=1"), to: .echo(Word("word"))) == nil)
        }
    }

    extension `HTTP.moved Tests` {

        @Test
        func `a request does not move to a route that cannot be printed`() throws {
            #expect(HTTP.moved(Rejects.self, try posting("/old"), to: .first("rejected")) == nil)
        }
    }
#endif
