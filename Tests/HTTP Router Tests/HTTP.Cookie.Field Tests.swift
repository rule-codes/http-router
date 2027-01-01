#if Cookie
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import IETF_RFC_3986
    import IETF_RFC_10025
    import IETF_RFC_9110
    import Optic_Case_Macro
    import Testing
    import Time

    @Prisms
    @Folds
    @Cases
    enum Session: Equatable, Sendable {
        case refresh(String)
    }

    extension Session: HTTP.Routable {

        static var router: some HTTP.Router.`Protocol`<Session> {
            Optic.Case.Coder(Session.cases.refresh) {
                .post
                HTTP.Segment("refresh")
                HTTP.Segment.End()
                Coder.Choice.Two(
                    HTTP.Body.Coded(UTF8Text()),
                    HTTP.Cookie.Field(.refreshToken, UTF8Text()),
                    absent: HTTP.Router.Error.mismatch
                )
            }
        }
    }

    @Suite
    struct `HTTP.Cookie.Field Tests` {

        static func request(cookie: String?) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/refresh"))
            if let cookie {
                request.headers.append(try IETF.RFC.`9110`.Field(name: "Cookie", value: cookie))
            }
            return request
        }

        @Test
        func `a cookie field matches when the body is absent`() throws {
            #expect(try HTTP.route(Session.self, try Self.request(cookie: "theme=dark; refresh_token=abc")) == .refresh("abc"))
        }

        @Test
        func `the body alternative wins when present`() throws {
            var request = try Self.request(cookie: "refresh_token=abc")
            try HTTP.Body.Coded(UTF8Text()).serialize("xyz", into: &request)
            #expect(try HTTP.route(Session.self, request) == .refresh("xyz"))
        }

        @Test
        func `a value outside the cookie grammar is not written`() throws {
            var request = try Self.request(cookie: nil)
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Cookie.Field(.refreshToken, UTF8Text()).serialize("a; injected=1", into: &request)
            }
            #expect(request.headers.first { $0.name == .cookie } == nil)
        }

        @Test
        func `a missing cookie is a mismatch`() {
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.route(Session.self, try Self.request(cookie: "theme=dark"))
            }
        }

        @Test
        func `a cookie field serializes and parses back`() throws {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            try HTTP.Cookie.Field(.refreshToken, UTF8Text()).serialize("abc", into: &request)
            try HTTP.Cookie.Field(.other, UTF8Text()).serialize("x", into: &request)
            #expect(request.headers.map(\.value.text) == ["refresh_token=abc; other=x"])
            #expect(try HTTP.Cookie.Field(.other, UTF8Text()).parse(&request) == "x")
        }

        @Test
        func `a value its coder does not write, or a header that would break, is not written`() throws {
            var request = try Self.request(cookie: nil)
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Cookie.Field(.other, Rejecting()).serialize("rejected", into: &request)
            }
            #expect(request.headers.isEmpty)
            request.headers.append(HTTP.Field(name: .cookie, value: .init(unchecked: "a=1\r\nb=2")))
            #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Cookie.Field(.other, UTF8Text()).serialize("x", into: &request) }
            #expect(request.headers.count == 1)
        }

        static func response(_ cookies: String...) -> HTTP.Router.Response {
            var response = HTTP.Router.Response.blank
            for cookie in cookies { response.headers.append(HTTP.Field(name: .setCookie, value: .init(unchecked: cookie))) }
            return response
        }

        @Test
        func `a set cookie is found by its name, and only that field is removed`() throws {
            var response = Self.response("no cookie", "refresh_token=abc", "other=1; Path=/", "other=2")
            #expect(try HTTP.Cookie.Set(.other, UTF8Text()).parse(&response) == "1")
            #expect(response.headers.map(\.value.text) == ["no cookie", "refresh_token=abc", "other=2"])
            #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Cookie.Set(.accessToken, UTF8Text()).parse(&response) }
        }

        @Test
        func `a set cookie that its coder refuses is neither read nor written`() throws {
            let cookie = HTTP.Cookie.Set(.other, Rejecting())
            var response = Self.response("other=rejected")
            #expect(throws: HTTP.Router.Error.malformed) { try cookie.parse(&response) }
            #expect(throws: HTTP.Router.Error.unprintable) { try cookie.serialize("rejected", into: &response) }
            #expect(throws: HTTP.Router.Error.unprintable) { try cookie.serialize("a; Domain=b", into: &response) }
            #expect(response.headers.count == 1)
        }
    }
#endif

#if Cookie
    extension `HTTP.Cookie.Field Tests` {

        @Test(arguments: [Duration.seconds(Int64.max) + .seconds(1), .seconds(Int64.min) - .seconds(1)])
        func `a cookie whose age is no number of seconds is not written`(age: Duration) throws {
            var response = HTTP.Router.Response.blank

            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Cookie.Set(.other, UTF8Text(), maxAge: age).serialize("a", into: &response)
            }
            #expect(response.headers.isEmpty)
        }

        @Test(arguments: [Duration.zero, .seconds(-1), .milliseconds(1500), .seconds(Int64.min)])
        func `a cookie whose age is not a positive number of whole seconds is not written`(age: Duration) throws {
            var response = HTTP.Router.Response.blank

            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Cookie.Set(.other, UTF8Text(), maxAge: age).serialize("a", into: &response)
            }
            #expect(response.headers.isEmpty)
        }

        @Test(arguments: [1, 60, Int64.max])
        func `the age of a cookie is written in seconds, up to the last one`(seconds: Int64) throws {
            var response = HTTP.Router.Response.blank

            try HTTP.Cookie.Set(.other, UTF8Text(), maxAge: .seconds(seconds)).serialize("a", into: &response)

            #expect(response.headers.map(\.value.text) == ["other=a; Max-Age=\(seconds)"])
        }

        @Test
        func `a cookie is written with its expiry and its same-site rule`() throws {
            var response = HTTP.Router.Response.blank

            let cookie = HTTP.Cookie.Set(.other, UTF8Text(), expires: Time.Instant(secondsSinceUnixEpoch: 0), sameSite: .strict)
            try cookie.serialize("a", into: &response)

            #expect(response.headers.map(\.value.text) == ["other=a; Expires=Thu, 01 Jan 1970 00:00:00 GMT; SameSite=Strict"])
        }

        @Test
        func `a cookie that a user agent would reject is not written`() throws {
            var response = HTTP.Router.Response.blank

            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Cookie.Set(.other, UTF8Text(), sameSite: IETF.RFC.`10025`.Set.Cookie.SameSite.none).serialize("a", into: &response)
            }
            #expect(response.headers.isEmpty)
        }
    }
#endif
