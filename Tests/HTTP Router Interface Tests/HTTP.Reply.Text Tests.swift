#if Interface
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IANA_Media_Types
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Reply.Text Tests` {

        @Test
        func `a text reply is the content of a successful response`() throws {
            var response = HTTP.Router.Response(status: .ok)
            try HTTP.Reply.Text(.html).serialize("<p>ü</p>", into: &response)

            #expect(response.headers[.contentType].first?.text == "text/html")
            #expect(try HTTP.Reply.Text().parse(&response) == "<p>ü</p>")
        }

        @Test
        func `an octet reply is the content as it is, and empty without content`() throws {
            var response = HTTP.Router.Response(status: .ok)
            response.content = [0, 255].map { Byte(bitPattern: $0) }
            #expect(try HTTP.Reply.Octets().parse(&response) == [0, 255].map { Byte(bitPattern: $0) })
            #expect(try HTTP.Reply.Octets().parse(&response) == [])
        }

        @Test
        func `neither reply reads a response that is no success`() {
            var response = HTTP.Router.Response(status: .notFound)
            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Reply.Text().parse(&response) }
            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Reply.Octets().parse(&response) }
        }

        @Test
        func `octets of a stated media type are written with it`() throws {
            var response = HTTP.Router.Response.blank

            try HTTP.Reply.Octets(type: "audio", subtype: "mpeg").serialize([1].map { Byte(bitPattern: $0) }, into: &response)

            #expect(response.headers[.contentType].map(\.text) == ["audio/mpeg"])
        }
    }
#endif
