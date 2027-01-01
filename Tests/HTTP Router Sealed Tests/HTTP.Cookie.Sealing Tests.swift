#if Sealed
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Sealed
    import IETF_RFC_10025
    import IETF_RFC_8439
    import IETF_RFC_9110
    import Random
    import Testing

    @Suite
    struct `HTTP.Cookie.Sealing Tests` {

        static let key = IETF.RFC.`8439`.Key(Swift.Array(0..<32))!

        static let other = IETF.RFC.`8439`.Key(Swift.Array(repeating: 7, count: 32))!

        static func sealing(_ key: IETF.RFC.`8439`.Key = key) throws -> HTTP.Cookie.Sealing {
            HTTP.Cookie.Sealing(try IETF.RFC.`10025`.Cookie.Name("session"), key: key) { (span: inout MutableRawSpan) throws(Random.Error) in
                for index in 0..<span.byteCount { span.storeBytes(of: 1, toByteOffset: index, as: Swift.UInt8.self) }
            }
        }

        static func response(_ cookies: Swift.String...) -> HTTP.Router.Response {
            var response = HTTP.Router.Response.blank
            for cookie in cookies {
                response.headers.append(HTTP.Field(name: .setCookie, value: HTTP.Field.Value(unchecked: cookie)))
            }
            return response
        }

        static func request(_ cookie: Swift.String) -> HTTP.Router.Request {
            var request = HTTP.Router.Request.blank
            request.headers.append(HTTP.Field(name: .cookie, value: HTTP.Field.Value(unchecked: cookie)))
            return request
        }

        static func value(of response: HTTP.Router.Response, at index: Swift.Int = 0) throws -> Swift.String {
            try IETF.RFC.`10025`.Set.Cookie.Received(response.headers[.setCookie][index].text).value
        }

        @Test
        func `a sealed cookie opens to the plain cookie`() throws {
            let sealing = try Self.sealing()
            let sent = try sealing.sealed(Self.response("session=member%2042; Max-Age=60; Path=/; HttpOnly"))
            let value = try Self.value(of: sent)
            let opened = sealing.opened(Self.request("theme=dark; session=\(value)"))
            #expect(opened.headers[.cookie].map(\.text) == ["theme=dark; session=member%2042"])
        }

        @Test
        func `sealing hides the value and keeps the attributes`() throws {
            let sent = try Self.sealing().sealed(Self.response("session=member42; Max-Age=60; Path=/; HttpOnly; SameSite=Lax"))
            let text = try #require(sent.headers[.setCookie].first?.text)
            #expect(!text.contains("member42"))
            #expect(text.hasPrefix("session="))
            #expect(text.hasSuffix("; Max-Age=60; Path=/; HttpOnly; SameSite=Lax"))
        }

        @Test
        func `other cookies and fields are not touched`() throws {
            var response = Self.response("theme=dark; Path=/", "session=member42")
            response.headers.append(HTTP.Field(name: .location, value: HTTP.Field.Value(unchecked: "/home")))
            let sent = try Self.sealing().sealed(response)
            #expect(sent.headers[.setCookie].first?.text == "theme=dark; Path=/")
            #expect(sent.headers[.location].first?.text == "/home")
            #expect(sent.status == response.status)
            let request = Self.request("theme=dark")
            #expect(try Self.sealing().opened(request).headers[.cookie].map(\.text) == ["theme=dark"])
        }

        @Test
        func `a cookie sealed with another key is removed`() throws {
            let value = try Self.value(of: try Self.sealing(Self.other).sealed(Self.response("session=member42")))
            let opened = try Self.sealing().opened(Self.request("theme=dark; session=\(value)"))
            #expect(opened.headers[.cookie].map(\.text) == ["theme=dark"])
        }

        @Test
        func `a plain cookie does not pass as a sealed one`() throws {
            let opened = try Self.sealing().opened(Self.request("session=member42"))
            #expect(opened.headers[.cookie].isEmpty)
        }

        @Test
        func `fields that are no cookie stay in their place`() throws {
            var request = Self.request("theme=dark")
            request.headers.append(HTTP.Field(name: .accept, value: HTTP.Field.Value(unchecked: "text/html")))
            #expect(try Self.sealing().opened(request).headers == request.headers)
            let response = Self.response("no cookie", "theme=dark")
            #expect(try Self.sealing().sealed(response).headers == response.headers)
        }

        @Test
        func `a sealed value that is no cookie value is removed`() throws {
            let sealing = try Self.sealing()
            var bytes: [Byte] = []
            _ = try HTTP.Body.Sealed(HTTP.Body.Octets(), key: sealing.key, fill: sealing.fill)
                .encode("a; admin=1".utf8.map(Byte.init(bitPattern:)), into: &bytes)
            let value = Swift.String(decoding: bytes.map(\.bitPattern), as: UTF8.self)
            #expect(sealing.opened(Self.request("theme=dark; session=\(value)")).headers[.cookie].map(\.text) == ["theme=dark"])
        }

        @Test
        func `a cookie is not sent plain where it cannot be sealed`() throws {
            let sealing = HTTP.Cookie.Sealing(try IETF.RFC.`10025`.Cookie.Name("session"), key: Self.key) {
                (_: inout MutableRawSpan) throws(Random.Error) in throw .entropyNotReady
            }
            #expect(throws: HTTP.Router.Error.unprintable) { try sealing.sealed(Self.response("session=member42")) }
        }
    }
#endif
