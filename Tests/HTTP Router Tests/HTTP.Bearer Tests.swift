#if Bearer
    import Coder
    import HTTP
    import HTTP_Router
    import IETF_RFC_3986
    import IETF_RFC_6750
    import IETF_RFC_9110
    import Optic_Case_Macro
    import Testing

    @Prisms
    @Folds
    @Cases
    enum Keys: Equatable, Sendable {
        case rotate(IETF.RFC.`6750`.Bearer)
        case revoke(IETF.RFC.`6750`.Bearer)
        case anonymous
    }

    extension Keys: HTTP.Routable {

        static var router: some HTTP.Router.`Protocol`<Keys> {
            Optic.Case.Coder(Keys.cases.rotate) {
                .post
                HTTP.Segment("keys")
                HTTP.Bearer()
                HTTP.Segment("rotate")
                HTTP.Segment.End()
            }
            Optic.Case.Coder(Keys.cases.revoke) {
                .post
                HTTP.Segment("keys")
                HTTP.Bearer()
                HTTP.Segment("revoke")
                HTTP.Segment.End()
            }
            Optic.Case.Coder(Keys.cases.anonymous) {
                .post
                HTTP.Segment("keys")
                HTTP.Segment("revoke")
                HTTP.Segment.End()
            }
        }
    }

    @Suite
    struct `HTTP.Bearer Tests` {

        static func request(_ target: String, authorization: String?) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target(target))
            if let authorization {
                request.headers.append(IETF.RFC.`9110`.Field(name: .authorization, value: .init(unchecked: authorization)))
            }
            return request
        }

        @Test
        func `a bearer is taken from the request, and written in place of the one that was there`() throws {
            var request = try Self.request("/", authorization: "Bearer old")
            try HTTP.Bearer().serialize(IETF.RFC.`6750`.Bearer(token: "new"), into: &request)
            #expect(request.headers[.authorization].map(\.text) == ["Bearer new"])
            #expect(try HTTP.Bearer().parse(&request) == IETF.RFC.`6750`.Bearer(token: "new"))
            #expect(request.headers.isEmpty)
        }

        @Test
        func `a bearer header matches and round-trips`() throws {
            let bearer = try IETF.RFC.`6750`.Bearer(token: "abc.def")
            let request = try HTTP.request(Keys.self, for: .rotate(bearer))
            #expect(request.headers[.authorization].map(\.text) == ["Bearer abc.def"])
            #expect(try HTTP.route(Keys.self, request) == .rotate(bearer))
        }

        @Test
        func `a failed branch restores the authorization header for the next branch`() throws {
            let call = try HTTP.route(Keys.self, try Self.request("/keys/revoke", authorization: "Bearer abc"))
            #expect(call == .revoke(try IETF.RFC.`6750`.Bearer(token: "abc")))
        }

        @Test
        func `a missing or non-bearer header is a mismatch`() throws {
            #expect(try HTTP.route(Keys.self, try Self.request("/keys/revoke", authorization: nil)) == .anonymous)
            #expect(try HTTP.route(Keys.self, try Self.request("/keys/revoke", authorization: "Basic abc")) == .anonymous)
            #expect(throws: HTTP.Router.Error.self) {
                try HTTP.route(Keys.self, try Self.request("/keys/rotate", authorization: "Basic abc"))
            }
        }
    }
#endif
