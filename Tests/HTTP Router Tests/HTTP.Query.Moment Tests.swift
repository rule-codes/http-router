#if Time
    import Coder
    import HTTP
    import HTTP_Router
    import IETF_RFC_9110
    import Testing
    import Time

    @Suite
    struct `HTTP.Query.Moment Tests` {

        @Test
        func `a moment is read and written as seconds since 1970`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/?from=86400"))
            let moment = try HTTP.Query.moment("from").parse(&request)
            #expect(moment == Time.Instant(secondsSinceUnixEpoch: 86400))
            var printed = HTTP.Router.Request(method: .get, target: try HTTP.Target("/"))
            try HTTP.Query.moment("from").serialize(moment, into: &printed)
            #expect(printed.target.reference == "/?from=86400")
        }
    }
#endif
