#if Either
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router_Reply
    import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_3986
    import IETF_RFC_6265
    import IETF_RFC_9110
    import Parser
    import Serializer
    import Testing

    private struct Retry: Swift.Error, Equatable {
        let reason: Word
    }

    private var reply:
        some Coding & Parsing<HTTP.Router.Response, Either<Retry, Word>, HTTP.Router.Error>
            & Serializing<Either<Retry, Word>, HTTP.Router.Response, HTTP.Router.Error>
    {
        HTTP.reply {
            HTTP.Reply.Success(
                HTTP.Reply.Redirect(to: Pages()).map(
                    to: { (page: Page) throws(HTTP.Router.Error) -> Word in
                        guard case .welcome(let word) = page else { throw .mismatch }
                        return word
                    },
                    from: { (word: Word) throws(HTTP.Router.Error) -> Page in .welcome(word) }
                )
            )
            HTTP.Reply.Refusal(
                HTTP.Reply.Redirect(to: Pages()).map(
                    to: { (page: Page) throws(HTTP.Router.Error) -> Retry in
                        guard case .retry(let reason) = page else { throw .mismatch }
                        return Retry(reason: reason)
                    },
                    from: { (retry: Retry) throws(HTTP.Router.Error) -> Page in .retry(retry.reason) }
                )
            )
        }
    }

    @Suite
    struct `HTTP.Reply.Redirect Tests` {

        @Test
        func `a redirect prints its page into Location with 303 and reads the page back`() throws {
            let redirect = HTTP.Reply.Redirect(to: Pages())

            var response = HTTP.Router.Response.blank
            try redirect.serialize(.welcome(Word("ada")), into: &response)
            #expect(response.status == .seeOther)
            #expect(response.headers[.location].first?.text == "/welcome/ada")
            #expect(response.content == nil)

            var input = response
            #expect(try redirect.parse(&input) == .welcome(Word("ada")))
            #expect(input.headers[.location].isEmpty)
        }

        @Test
        func `a success and a refusal each send the browser to their own page`() throws {
            var welcome = HTTP.Router.Response.blank
            try reply.serialize(.right(Word("ada")), into: &welcome)
            #expect(welcome.status == .seeOther)
            #expect(welcome.headers[.location].first?.text == "/welcome/ada")
            #expect(try reply.parse(&welcome) == .right(Word("ada")))

            var retry = HTTP.Router.Response.blank
            try reply.serialize(.left(Retry(reason: Word("email"))), into: &retry)
            #expect(retry.status == .seeOther)
            #expect(retry.headers[.location].first?.text == "/retry/email")
            #expect(try reply.parse(&retry) == .left(Retry(reason: Word("email"))))
        }

        @Test
        func `a redirect as a success prints its page into Location`() throws {
            let reply = HTTP.reply {
                HTTP.redirect(to: Pages())
            }

            var response = HTTP.Router.Response.blank
            try reply.serialize(.right(.welcome(Word("ada"))), into: &response)
            #expect(response.status == .seeOther)
            #expect(response.headers[.location].first?.text == "/welcome/ada")
        }

        @Test
        func `a redirect of another status is a mismatch and one without a page it reads is not read`() throws {
            let redirect = HTTP.Reply.Redirect(.found, to: Pages())

            var found = HTTP.Router.Response.blank
            try redirect.serialize(.retry(Word("x")), into: &found)
            #expect(found.status == .found)

            var other = found
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.Reply.Redirect(to: Pages()).parse(&other)
            }

            var missing = HTTP.Router.Response(status: .found)
            #expect(throws: HTTP.Router.Error.malformed) {
                try redirect.parse(&missing)
            }

            var elsewhere = HTTP.Router.Response(status: .found)
            elsewhere.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/nowhere/x")))
            #expect(throws: HTTP.Router.Error.mismatch) {
                try redirect.parse(&elsewhere)
            }
        }

        @Test
        func `a redirect replaces an earlier Location and removes the content`() throws {
            var response = HTTP.Router.Response.blank
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/old")))
            response.content = bytes("old")
            try HTTP.Reply.Redirect(to: Pages()).serialize(.welcome(Word("ada")), into: &response)
            #expect(response.headers[.location].map(\.text) == ["/welcome/ada"])
            #expect(response.content == nil)
        }

        @Test
        func `a redirect whose Location is no target is malformed`() {
            var response = HTTP.Router.Response(status: .seeOther)
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/a b")))
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Reply.Redirect(to: Pages()).parse(&response)
            }
        }

        @Test(arguments: [HTTP.Target.asterisk, .resource(.init(unchecked: "https://example.com/\r\nSet-Cookie: a=b"))])
        func `a page that no Location can hold is unprintable and writes nothing`(target: HTTP.Target) {
            var response = HTTP.Router.Response.blank
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Reply.Redirect(to: Targets()).serialize(target, into: &response)
            }
            #expect(response == .blank)
        }

        @Test
        func `an optional reply prints nothing as 204 without content and reads both back`() throws {
            let optional = HTTP.Reply.Optional(HTTP.Reply.Redirect(to: Pages()))

            var quiet = HTTP.Router.Response.blank
            try optional.serialize(nil, into: &quiet)
            #expect(quiet.status == .noContent)
            #expect(quiet.content == nil)
            #expect(quiet.headers[.location].isEmpty)
            #expect(try optional.parse(&quiet) == nil)

            var shown = HTTP.Router.Response.blank
            try optional.serialize(.welcome(Word("ada")), into: &shown)
            #expect(shown.headers[.location].first?.text == "/welcome/ada")
            #expect(try optional.parse(&shown) == .welcome(Word("ada")))

            var other = HTTP.Router.Response(status: .found)
            #expect(throws: HTTP.Router.Error.mismatch) {
                try optional.parse(&other)
            }
        }

        @Test
        func `a carried redirect sends a browser to the page and gives a client the value from its body`() throws {
            let carried = HTTP.Reply.Carried(HTTP.Reply.Redirect(to: Pages()), Said()) { (page: Page) throws(HTTP.Router.Error) -> Page in
                guard case .welcome(let word) = page else { throw .unprintable }
                return .welcome(Word("\(word)-page"))
            }

            var response = HTTP.Router.Response.blank
            try carried.serialize(.welcome(Word("ada")), into: &response)
            #expect(response.status == .seeOther)
            #expect(response.headers[.location].first?.text == "/welcome/ada-page")
            #expect(response.content == [Byte](utf8: "welcome ada"))

            var input = response
            #expect(try carried.parse(&input) == .welcome(Word("ada")))
            #expect(input.headers[.location].isEmpty)
            #expect(input.content == nil)

            var bare = HTTP.Router.Response.blank
            try HTTP.Reply.Redirect(to: Pages()).serialize(.welcome(Word("ada")), into: &bare)
            #expect(throws: HTTP.Router.Error.malformed) {
                try carried.parse(&bare)
            }
        }

        @Test
        func `a reply writes and reads a header`() throws {
            let tag = HTTP.Header.Field<HTTP.Router.Response, Word>(.location)
            var response = HTTP.Router.Response.blank
            try tag.serialize(Word("/elsewhere"), into: &response)
            #expect(response.headers[.location].first?.text == "/elsewhere")
            #expect(try tag.parse(&response) == Word("/elsewhere"))
            #expect(response.headers[.location].isEmpty)
        }

        #if Cookie
            @Test
            func `a reply writes and reads a cookie`() throws {
                let session = try IETF.RFC.`6265`.Cookie.Name("session")
                let other = try IETF.RFC.`6265`.Cookie.Name("theme")
                let cookie = HTTP.Cookie.Set(session, Text(), path: try IETF.RFC.`3986`.URI.Path("/"), maxAge: .seconds(60), httpOnly: true, extensions: ["SameSite=Lax"])
                var reply = HTTP.Router.Response.blank
                try HTTP.Cookie.Set(other, Text()).serialize("dark", into: &reply)
                try cookie.serialize("s1", into: &reply)
                #expect(reply.headers[.setCookie].map(\.text) == ["theme=dark", "session=s1; Max-Age=60; Path=/; HttpOnly; SameSite=Lax"])
                #expect(try cookie.parse(&reply) == "s1")
                #expect(reply.headers[.setCookie].map(\.text) == ["theme=dark"])
                #expect(throws: HTTP.Router.Error.mismatch) {
                    try cookie.parse(&reply)
                }
            }
        #endif
    }

    private struct Said: Coding {

        typealias Input = HTTP.Router.Response

        typealias Output = Page

        typealias Buffer = HTTP.Router.Response

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Page {
            guard let content = input.content else { throw .malformed }
            let words = Swift.String(decoding: content.map(\.bitPattern), as: UTF8.self).split(separator: " ").map(Swift.String.init)
            guard words.count == 2 else { throw .malformed }
            let word = Word(words[1])
            input.content = nil
            switch words[0] {
            case "welcome": return .welcome(word)
            case "retry": return .retry(word)
            default: throw .malformed
            }
        }

        func serialize(_ output: Page, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            switch output {
            case .welcome(let word): buffer.content = [Byte](utf8: "welcome \(word)")
            case .retry(let word): buffer.content = [Byte](utf8: "retry \(word)")
            }
        }
    }

    private struct Text: HTTP.Body.Coder.`Protocol`, Sendable {

        typealias Input = [Byte]

        typealias Output = Swift.String

        typealias Buffer = [Byte]

        typealias Failure = Never

        typealias Body = Never

        static var contentType: HTTP.MediaType { .plain }

        func parse(_ input: inout [Byte]) -> Swift.String {
            let text = Swift.String(decoding: input.map(\.bitPattern), as: UTF8.self)
            input = []
            return text
        }

        func serialize(_ output: Swift.String, into buffer: inout [Byte]) {
            buffer.append(contentsOf: output.utf8.map(Byte.init(bitPattern:)))
        }
    }
#endif
