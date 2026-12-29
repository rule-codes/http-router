#if Either
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Reply
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Parser
    import Serializer
    import Testing

    @Suite
    struct `HTTP.Reply.Anchored Tests` {

        @Test
        func `an anchored redirect prints its fragment after the page and reads both back`() throws {
            let anchored = HTTP.Reply.Anchored(to: Pages(), at: Spots())

            var response = HTTP.Router.Response.blank
            try anchored.serialize((.welcome(Word("ada")), .section("mail")), into: &response)
            #expect(response.status == .seeOther)
            #expect(response.headers[.location].first?.text == "/welcome/ada#section-mail")
            var input = response
            let read = try anchored.parse(&input)
            #expect(read.page == .welcome(Word("ada")))
            #expect(read.anchor == .section("mail"))
            #expect(input.headers[.location].isEmpty)

            var top = HTTP.Router.Response.blank
            try anchored.serialize((.retry(Word("x")), .top), into: &top)
            #expect(top.headers[.location].first?.text == "/retry/x")
            #expect(try anchored.parse(&top).anchor == .top)

            var unknown = HTTP.Router.Response(status: .seeOther)
            unknown.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/welcome/ada#elsewhere")))
            #expect(throws: HTTP.Router.Error.mismatch) {
                try anchored.parse(&unknown)
            }
        }

        @Test
        func `an anchored redirect replaces an earlier Location and removes the content`() throws {
            var response = HTTP.Router.Response.blank
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/old")))
            response.content = bytes("old")
            try HTTP.Reply.Anchored(to: Pages(), at: Spots()).serialize((.welcome(Word("ada")), .top), into: &response)
            #expect(response.headers[.location].map(\.text) == ["/welcome/ada"])
            #expect(response.content == nil)
        }

        @Test
        func `an anchored redirect of another status is a mismatch and one without a Location is malformed`() {
            let anchored = HTTP.Reply.Anchored(to: Pages(), at: Spots())

            var other = HTTP.Router.Response(status: .found)
            #expect(throws: HTTP.Router.Error.mismatch) { try anchored.parse(&other) }

            var missing = HTTP.Router.Response(status: .seeOther)
            #expect(throws: HTTP.Router.Error.malformed) { try anchored.parse(&missing) }
        }

        @Test(arguments: ["/a b", "/welcome/ada#a b"])
        func `a Location whose page or fragment is not valid is malformed`(location: Swift.String) {
            var response = HTTP.Router.Response(status: .seeOther)
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: location)))
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Reply.Anchored(to: Pages(), at: Spots()).parse(&response)
            }
        }

        @Test
        func `a fragment that the anchor leaves unread is a mismatch`() {
            var response = HTTP.Router.Response(status: .seeOther)
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/welcome/ada#mail")))
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.Reply.Anchored(to: Pages(), at: Unanchored()).parse(&response)
            }
        }

        @Test(arguments: [HTTP.Target.asterisk, .resource(.init(unchecked: "https://example.com/\r\nSet-Cookie: a=b"))])
        func `a page that no Location can hold is unprintable and writes nothing`(target: HTTP.Target) {
            var response = HTTP.Router.Response.blank
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Reply.Anchored(to: Targets(), at: Spots()).serialize((target, .top), into: &response)
            }
            #expect(response == .blank)
        }
    }

    private struct Unanchored: Coding {

        typealias Input = IETF.RFC.`3986`.URI.Fragment?

        typealias Output = Void

        typealias Buffer = IETF.RFC.`3986`.URI.Fragment?

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        func parse(_ input: inout IETF.RFC.`3986`.URI.Fragment?) throws(HTTP.Router.Error) {}

        func serialize(_ output: Void, into buffer: inout IETF.RFC.`3986`.URI.Fragment?) throws(HTTP.Router.Error) {}
    }
#endif
