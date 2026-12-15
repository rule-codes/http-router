#if Interface
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Operation
    import Optic
    import Parser
    import Serializer
    import Tagged
    import Testing

    private struct Unprintable: Coding {

        enum Refusal: Swift.Error {
            case refused
        }

        typealias Input = ArraySlice<Byte>

        typealias Output = String

        typealias Buffer = [Byte]

        typealias Failure = Refusal

        func parse(_ input: inout ArraySlice<Byte>) throws(Refusal) -> String {
            throw .refused
        }

        func serialize(_ output: String, into buffer: inout [Byte]) throws(Refusal) {
            throw .refused
        }
    }

    @Suite
    struct `HTTP.Router Tests` {

        @Test
        func `field coders mismatch on parse and set their field on serialize`() throws {
            var request = HTTP.Router.Request.blank
            try HTTP.Method.Exact(.post).serialize((), into: &request)
            try HTTP.Target.Exact(HTTP.Target("/echo")).serialize((), into: &request)
            #expect(request.method == .post)
            #expect(try request.target == HTTP.Target("/echo"))

            var input = request
            try HTTP.Method.Exact(.post).parse(&input)
            try HTTP.Target.Exact(HTTP.Target("/echo")).parse(&input)
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.Method.Exact(.get).parse(&input)
            }
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.Target.Exact(.asterisk).parse(&input)
            }
        }

        @Test
        func `the content bridge round trips and commits on trailing or missing bytes`() throws {
            let content = HTTP.Content<HTTP.Router.Request, Swift.String.Coder.Lossless<Limit>>(Swift.String.Coder.Lossless<Limit>())
            var request = HTTP.Router.Request.blank
            try content.serialize(Limit(7), into: &request)
            #expect(request.content == bytes("7"))

            var input = request
            #expect(try content.parse(&input) == Limit(7))
            #expect(input.content == nil)

            var missing = HTTP.Router.Request.blank
            #expect(throws: HTTP.Router.Error.malformed) {
                try content.parse(&missing)
            }

            var refused = HTTP.Router.Request(method: .post, target: .asterisk)
            refused.content = bytes("anything")
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Content(Unprintable()).parse(&refused)
            }
            var buffer = HTTP.Router.Request.blank
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Content(Unprintable()).serialize("anything", into: &buffer)
            }
            #expect(buffer.content == nil)
        }

        @Test
        func `a mismatching arm retries and a malformed arm commits`() throws {
            var name = HTTP.Router.Request(method: .post, target: try HTTP.Target("/same"))
            name.content = bytes("hello")
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.route(Committed.self, name)
            }

            var count = name
            count.content = bytes("4")
            guard case .count(let application) = try HTTP.route(Committed.self, count) else {
                Issue.record("expected the count branch")
                return
            }
            #expect(application.input.limit == Limit(4))

            var unknown = HTTP.Router.Request(method: .get, target: try HTTP.Target("/same"))
            unknown.content = bytes("4")
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.route(Committed.self, unknown)
            }
        }

        @Test
        func `a domain router round trips its calls`() throws {
            let echo = try HTTP.request(Fixture.self, for: .echo(Word("Ada")))
            #expect(echo.method == .post)
            #expect(try echo.target == HTTP.Target("/echo"))
            #expect(echo.content == bytes("Ada"))
            guard case .echo(let application) = try HTTP.route(Fixture.self, echo) else {
                Issue.record("expected the echo branch")
                return
            }
            #expect(application.input.word == Word("Ada"))

            let shout = try HTTP.request(Fixture.self, for: .shout(Word("Ada")))
            #expect(try shout.target == HTTP.Target("/shout"))
            guard case .shout(let shouted) = try HTTP.route(Fixture.self, shout) else {
                Issue.record("expected the shout branch")
                return
            }
            #expect(shouted.input.word == Word("Ada"))
        }

        @Test
        func `a router value routes and prints like its domain`() throws {
            let echo = try HTTP.request(Fixture.router, for: .echo(Word("Ada")))
            #expect(try echo.target == HTTP.Target("/echo"))
            guard case .echo(let application) = try HTTP.route(Fixture.router, echo) else {
                Issue.record("expected the echo branch")
                return
            }
            #expect(application.input.word == Word("Ada"))
            var trailing = echo
            trailing.target = try HTTP.Target("/echo/more")
            #expect(throws: HTTP.Router.Error.self) { try HTTP.route(Fixture.router, trailing) }
        }

        @Test
        func `a noncopyable root routes its calls from a borrow`() throws {
            let consumeRequest = try HTTP.request(
                Linear.self,
                for: Linear.Call.owned(.consume(Owned.Token(value: 4)))
            )
            let consumeRequestAgain = try HTTP.request(
                Linear.self,
                for: Linear.Call.owned(.consume(Owned.Token(value: 4)))
            )
            #expect(try consumeRequest.target == HTTP.Target("/consume"))
            #expect(consumeRequest.content == bytes("4"))
            #expect(consumeRequest == consumeRequestAgain)
            let routedConsume = try HTTP.route(Linear.self, consumeRequest)
            var value = 0
            let visited = Linear.Call.folds.owned(routedConsume) { owned in
                _ = Owned.Call.folds.consume(owned) { application in
                    value = application.input.token.value
                }
            }
            #expect(visited)
            #expect(value == 4)

            let respond = Linear.Call.single(.respond(Limit(4)))
            let respondRequest = try HTTP.request(Linear.self, for: respond)
            #expect(try respondRequest.target == HTTP.Target("/respond"))
            let routedRespond = try HTTP.route(Linear.self, respondRequest)
            var limit = Limit(0)
            _ = Linear.Call.folds.single(routedRespond) { single in
                limit = Single.Call.folds.respond.extract(single)?.input.limit ?? Limit(0)
            }
            #expect(limit == Limit(4))
        }

        @Test
        func `serializing a call no arm owns is a mismatch`() throws {
            var buffer = HTTP.Router.Request.blank
            #expect(throws: HTTP.Router.Error.mismatch) {
                try Optic.Case.Coder(Linear.Call.cases.single, absent: HTTP.Router.Error.mismatch) { Single.router }
                    .serialize(Linear.Call.owned(.consume(Owned.Token(value: 1))), into: &buffer)
            }
            #expect(buffer == HTTP.Router.Request.blank)
        }

        @Test
        func `a three-level domain routes through nested cases`() throws {
            let deep = try HTTP.request(Root.self, for: .middle(.leaf(.op(Word("deep")))))
            #expect(deep.method == .put)
            #expect(try deep.target == HTTP.Target("/leaf"))
            #expect(deep.content == bytes("deep"))
            guard case .middle(.leaf(.op(let op))) = try HTTP.route(Root.self, deep) else {
                Issue.record("expected the leaf operation")
                return
            }
            #expect(op.input.word == Word("deep"))

            let ping = try HTTP.request(Root.self, for: .ping())
            #expect(ping.method == .get)
            #expect(ping.content == nil)
            guard case .ping = try HTTP.route(Root.self, ping) else {
                Issue.record("expected the ping branch")
                return
            }

            var extra = ping
            extra.content = bytes("noise")
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.route(Root.self, extra)
            }
        }

        @Test
        func `sixteen request routes are one alternation`() throws {
            for call in [Wide.Call.c1(Word("a")), .c9(Word("i")), .c16(Word("p"))] {
                let request = try HTTP.request(Wide.self, for: call)
                let routed = try HTTP.route(Wide.self, request)
                #expect(try HTTP.request(Wide.self, for: routed) == request)
            }
            let unknown = HTTP.Router.Request(method: .post, target: try HTTP.Target("/c17"))
            #expect(throws: HTTP.Router.Error.mismatch) {
                try HTTP.route(Wide.self, unknown)
            }
        }

        @Test
        func `a site embeds a domain's calls beside its own pages`() throws {
            let api = try HTTP.request(Site.self, for: .api(.echo(Word("a"))))
            let domain = try HTTP.request(Fixture.self, for: .echo(Word("a")))
            #expect(api == domain)

            let home = try HTTP.request(Site.self, for: .home)
            #expect(home.method == .get)
            #expect(home.content == nil)
            #expect(try HTTP.target(Site.self, for: .home) == HTTP.Target("/"))
            #expect(try HTTP.target(Site.self, for: .api(.shout(Word("a")))) == HTTP.Target("/shout"))

            guard case .home = try HTTP.route(Site.self, home) else {
                Issue.record("expected the home page")
                return
            }
            guard case .api(.echo(let application)) = try HTTP.route(Site.self, api) else {
                Issue.record("expected the echo operation")
                return
            }
            #expect(application.input.word == Word("a"))
        }

        @Test
        func `an operation's router reads and prints only that operation's calls of its owner`() throws {
            let call = Leaf.Op.call(.init(Word("a")))
            var request = HTTP.Router.Request.blank
            try Leaf.Op.router.serialize(call, into: &request)
            #expect(request.method == .put)
            #expect(try request.target == HTTP.Target("/leaf"))

            var input = request
            guard case .op(let application) = try Leaf.Op.router.parse(&input) else {
                Issue.record("expected the op operation")
                return
            }
            #expect(application.input.word == Word("a"))
        }
    }
#endif
