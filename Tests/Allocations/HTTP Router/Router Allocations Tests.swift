#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Optic
    import Either
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_3986
    import IETF_RFC_6265
    import IETF_RFC_6750
    import IETF_RFC_9110
    import Parser
    import Serializer
    import Testing

    private func made<Value, Failure: Swift.Error>(_ make: () throws(Failure) -> Value) -> Value {
        do throws(Failure) {
            return try make()
        } catch {
            fatalError("\(error)")
        }
    }

    private struct Text: HTTP.Body.Coder.`Protocol` {
        typealias Input = [Byte]
        typealias Buffer = [Byte]
        typealias Output = Swift.String
        typealias Failure = Never
        typealias Body = Never

        static var contentType: HTTP.MediaType { .octetStream }

        func parse(_ input: inout [Byte]) -> Swift.String {
            let text = Swift.String(decoding: input.map(\.bitPattern), as: UTF8.self)
            input = []
            return text
        }

        func serialize(_ output: Swift.String, into buffer: inout [Byte]) {
            for unit in output.utf8 { buffer.append(Byte(bitPattern: unit)) }
        }
    }

    private struct Ping: Coding {
        typealias Input = HTTP.Router.Request
        typealias Output = Swift.Void
        typealias Buffer = HTTP.Router.Request
        typealias Failure = HTTP.Router.Error
        typealias Body = Never

        func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try HTTP.Segment("ping").parse(&input)
        }

        func serialize(_ output: Swift.Void, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try HTTP.Segment("ping").serialize((), into: &buffer)
        }
    }

    private enum Pinged: HTTP.Routable {
        static var router: Ping { return Ping() }
    }

    private enum Fixture {
        static let ping: HTTP.Router.Request = made { () throws(HTTP.Router.Error) in try HTTP.request(Ping(), for: ()) }

        static let empty = HTTP.Router.Request.blank

        static let exact = HTTP.Router.Request(method: .get, target: Fixture.target)

        static let absolute = HTTP.Router.Request(method: .get, target: .resource(Fixture.uri))

        static let full: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .post, target: made { try HTTP.Target("/a/7/b?name=x&n=3&k=v") })
            request.headers.append(HTTP.Field(name: .authorization, value: .init(unchecked: "Bearer abc")))
            request.headers.append(HTTP.Field(name: .accept, value: .init(unchecked: "text/plain")))
            request.headers.append(HTTP.Field(name: .cookie, value: .init(unchecked: "token=abc")))
            request.headers.append(HTTP.Field(name: Fixture.tag, value: .init(unchecked: "1")))
            request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/octet-stream")))
            request.content = [Byte(bitPattern: 0x61)]
            return request
        }()

        static let bearer = made { try IETF.RFC.`6750`.Bearer(token: "abc") }

        static let cookie = made { try IETF.RFC.`6265`.Cookie.Name("token") }

        static let target = made { try HTTP.Target("/a") }

        static let uri = made { try IETF.RFC.`3986`.URI("https://example.com/a") }

        static let tag = made { try HTTP.Field.Name("X-Tag-One") }

        static let fields = [HTTP.Field(name: Fixture.tag, value: .init(unchecked: "1"))]

        static let pairs = [HTTP.Query.Pair("k", "v")]
    }

    private enum Printing {
        static let count = HTTP.Query.Field<Int>("n")

        static let heads = HTTP.Router.Heads(Printing.count)

        static let path: IETF.RFC.`3986`.URI.Path = ["a"]

        static let numbers = [1, 2, 3]

        static let routes = HTTP.Router.Routes(Coder.Choice.Balanced.Leaf(Printing.count))

        static let media = HTTP.Body.Media([Byte(bitPattern: 0x61)])

        static let coded = HTTP.Body.Media.Coder()

        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let prism = Optic<Int, Int, Int, Int>.Prism(match: { .right($0) }, embed: { $0 })
    }

    extension Allocations {
        @Test
        func `router builders`() {
            Self.record("Coder.Builder.buildExpression(_:)", expected: 0) {
                Benchmark.consume(Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>.buildExpression(HTTP.Method.post))
            }
            Self.record("HTTP.Router.Builder.buildExpression(_:)", expected: 0) {
                Benchmark.consume(HTTP.Router.Builder<Swift.Void>.buildExpression(Ping()))
            }
            Self.record("HTTP.Router.Builder.buildPartialBlock(first:)", expected: 0) {
                Benchmark.consume(HTTP.Router.Builder<Swift.Void>.buildPartialBlock(first: Ping()))
            }
            Self.record("HTTP.Router.Builder.buildPartialBlock(accumulated:next:)", expected: 0) {
                Benchmark.consume(HTTP.Router.Builder<Swift.Void>.buildPartialBlock(accumulated: Coder.Choice.Balanced.Vacant(Ping()), next: Ping()))
            }
        }

        @Test
        func `a literal path keeps its parts in one array`() {
            Self.record("Coder.Builder.buildExpression(_: Swift.String)", expected: 1) {
                Benchmark.consume(Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>.buildExpression("a"))
            }
        }

        @Test
        func `routes of a domain`() {
            Self.record("HTTP.request(_:for:)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.request(Pinged.self, for: ()))
                } catch {}
            }
            Self.record("HTTP.route(_:_:)", expected: 0) {
                do {
                    Benchmark.consume(try HTTP.route(Pinged.self, Fixture.ping))
                } catch {}
            }
            Self.record("HTTP.target(_:for:)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.target(Pinged.self, for: ()))
                } catch {}
            }
            Self.record("HTTP.moved(_:_:to:)", expected: 1) {
                Benchmark.consume(HTTP.moved(Pinged.self, Fixture.full, to: ()))
            }
            Self.record("Coding.request(for:)", expected: 1) {
                do {
                    Benchmark.consume(try Ping().request(for: ()))
                } catch {}
            }
            Self.record("Coding.call(for:)", expected: 0) {
                do {
                    Benchmark.consume(try Ping().call(for: Fixture.ping))
                } catch {}
            }
            Self.record("Coding.target(for:)", expected: 1) {
                do {
                    Benchmark.consume(try Ping().target(for: ()))
                } catch {}
            }
            Self.record("HTTP.Message.Request.blank", expected: 0) {
                Benchmark.consume(HTTP.Message.Request<[Byte]>.blank)
            }
            Self.record("HTTP.Message.Response.blank", expected: 0) {
                Benchmark.consume(HTTP.Message.Response<[Byte]>.blank)
            }
        }

        @Test
        func `field coders`() {
            Self.record("HTTP.Method.Exact.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Method.Exact(.post))
            }
            Self.record("HTTP.Method.Exact.parse(_:)", expected: 0) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Method.Exact(.post).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Method.Exact.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Method.Exact(.post).serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Target.Exact.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Target.Exact(Fixture.target))
            }
            Self.record("HTTP.Target.Exact.parse(_:)", expected: 1) {
                var input = Fixture.exact
                do {
                    Benchmark.consume(try HTTP.Target.Exact(Fixture.target).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Target.Exact.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Target.Exact(Fixture.target).serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Target.Rest.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Target.Rest<Swift.String>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Target.Rest.serialize(_:into:)", expected: 4) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Target.Rest<Swift.String>().serialize("/a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Target.Value.parse(_:)", expected: 1) {
                var input = Fixture.absolute
                do {
                    Benchmark.consume(try HTTP.Target.Value().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Target.Value.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Target.Value().serialize(Fixture.uri, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Bearer.parse(_:)", expected: 2) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Bearer().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Bearer.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Bearer().serialize(Fixture.bearer, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Header.Exact.init(_:_:)", expected: 0) {
                Benchmark.consume(HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/plain")))
            }
            Self.record("HTTP.Header.Exact.parse(_:)", expected: 2) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/plain")).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Header.Exact.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/plain")).serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Header.Field.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Header.Field<HTTP.Router.Request, Swift.String>(Fixture.tag))
            }
            Self.record("HTTP.Header.Field.parse(_:)", expected: 2) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Header.Field<HTTP.Router.Request, Swift.String>(Fixture.tag).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Header.Field.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Header.Field<HTTP.Router.Request, Swift.String>(Fixture.tag).serialize("1", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Header.Field.Optional.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Header.Field<HTTP.Router.Request, Swift.String>.Optional(Fixture.tag))
            }
            Self.record("HTTP.Header.Field.Optional.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Header.Field<HTTP.Router.Request, Swift.String>.Optional(Fixture.tag).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Header.Field.Optional.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Header.Field<HTTP.Router.Request, Swift.String>.Optional(Fixture.tag).serialize("1", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Header.Fields.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "X-Tag-").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Header.Fields.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "X-Tag-").serialize(Fixture.fields, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Cookie.Field.init(_:_:)", expected: 0) {
                Benchmark.consume(HTTP.Cookie.Field(Fixture.cookie, Text()))
            }
            Self.record("HTTP.Cookie.Field.parse(_:)", expected: 5) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Cookie.Field(Fixture.cookie, Text()).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Cookie.Field.serialize(_:into:)", expected: 3) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Cookie.Field(Fixture.cookie, Text()).serialize("abc", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `query and segment coders`() {
            Self.record("HTTP.Query.Field.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Query.Field<Swift.String>("name").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Query.Field.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Query.Field<Swift.String>("name").serialize("x", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Query.Field.Optional.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Query.Field<Swift.String>.Optional("name").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Query.Field.Optional.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Query.Field<Swift.String>.Optional("name").serialize("x", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Query.Pair.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Query.Pair("k", "v").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Query.Pair.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Query.Pair("k", "v").serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Query.Pairs.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Query.Pairs().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Query.Pairs.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Query.Pairs().serialize(Fixture.pairs, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segment.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segment("a").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segment.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Segment("a").serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segments.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segments("/a/7").parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segments.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Segments("/a/7").serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segment.Value.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segment.Value<Swift.String>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segment.Value.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Segment.Value<Swift.String>().serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segment.End.parse(_:)", expected: 0) {
                var input = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Segment.End().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segment.End.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Segment.End().serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `body coders`() {
            Self.record("HTTP.Body.Bytes.parse(_:)", expected: 0) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Body.Bytes().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Bytes.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                HTTP.Body.Bytes().serialize([Byte(bitPattern: 0x61)], into: &buffer)
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Octets.parse(_:)", expected: 0) {
                var input: [Byte] = [Byte(bitPattern: 0x61)]
                do {
                    Benchmark.consume(try HTTP.Body.Octets().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Octets.serialize(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                HTTP.Body.Octets().serialize([Byte(bitPattern: 0x61)], into: &buffer)
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Coder.`Protocol`.decode(_:as:)", expected: 1) {
                var input: [Byte] = [Byte(bitPattern: 0x61)]
                Benchmark.consume(Text().decode(&input, as: .octetStream))
            }
            Self.record("HTTP.Body.Coder.`Protocol`.encode(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                Benchmark.consume(Text().encode("a", into: &buffer))
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Coded.parse(_:)", expected: 2) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Body.Coded(Text()).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Coded.serialize(_:into:)", expected: 3) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Body.Coded(Text()).serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Content.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Content<HTTP.Router.Request, Swift.String.Coder>(Swift.String.Coder()))
            }
            Self.record("HTTP.Content.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Content<HTTP.Router.Request, Swift.String.Coder>(Swift.String.Coder()).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Content.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Content<HTTP.Router.Request, Swift.String.Coder>(Swift.String.Coder()).serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `printing into a blank request`() {
            Self.record("HTTP.Router.Heads.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try Printing.heads.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.request(_: Router, for: Router.Output)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.request(Printing.count, for: 1))
                } catch {}
            }
            Self.record("HTTP.Segments.Path.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Segments.Path().serialize(Printing.path, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segments.Value.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Segments.Value<Int>().serialize(Printing.numbers, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `routes as one tree`() {
            Self.record("HTTP.Router.Routes.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Router.Routes(Coder.Choice.Balanced.Leaf(Printing.count)))
            }
            Self.record("HTTP.Router.Routes.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try Printing.routes.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Router.Routes.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try Printing.routes.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `first storage of what is printed`() {
            Self.record("Coder.Choice.Balanced.Leaf.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try Coder.Choice.Balanced.Leaf(Printing.count).serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Media.Coder.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try Printing.coded.serialize(Printing.media, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Optional.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Body.Optional(Printing.count).serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Text.serialize(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                HTTP.Body.Text().serialize("a", into: &buffer)
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segments.Address.serialize(_:into:)", expected: 4) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Segments.Address<Int>().serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Segments.Reserved.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Segments.Reserved<Int>().serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Target.Origin.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Target.Origin("a").serialize((), into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `kept routers and cases`() {
            Self.record("HTTP.Router.Shared.init(_:)", expected: 3) {
                Benchmark.consume(HTTP.Router.Shared<Swift.Void> { Ping() })
            }
            Self.record("Optic.Case.Coder.init(_: Optic::Optic<Source, Source, Focus, Focus>.Prism, content: () -> Content)", expected: 1) {
                Benchmark.consume(
                    Optic<Int, Int, Int, Int>.Case.Coder<HTTP.Router.Request, HTTP.Query.Field<Int>>(Printing.prism, content: { Printing.count })
                )
            }
        }

        @Test
        func `parsers read a request that they accept`() {
            Self.record("HTTP.Router.Heads.parse(_:)", expected: 3) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try Printing.heads.parse(&input))
                } catch {}
            }
            Self.record("Coder.Choice.Balanced.Leaf.parse(_:refused:)", expected: 3) {
                var input = Fixture.full
                var refused: HTTP.Router.Refusal?
                do {
                    Benchmark.consume(try Coder.Choice.Balanced.Leaf(Printing.count).parse(&input, refused: &refused))
                } catch {}
            }
            Self.record("HTTP.Segments.Address.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segments.Address<Swift.String>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segments.Path.parse(_:)", expected: 0) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segments.Path().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segments.Reserved.parse(_:)", expected: 0) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segments.Reserved<Swift.String>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segments.Value.parse(_:)", expected: 1) {
                var input = Fixture.full
                do {
                    Benchmark.consume(try HTTP.Segments.Value<Swift.String>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Text.parse(_:)", expected: 1) {
                var input: [Byte] = [Byte(bitPattern: 0x61)]
                do {
                    Benchmark.consume(try HTTP.Body.Text().parse(&input))
                } catch {}
            }
        }

        @Test
        func `a host prefix is written from its header`() {
            Self.record("HTTP.Target.Prefix.serialize(_:into:)", expected: 7) {
                var buffer = Fixture.full
                do {
                    try HTTP.Target.Prefix("{X-Tag-One}.").serialize((), into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a host target allocates its URI value`() {
            Self.record("HTTP.Target.Host.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    try HTTP.Target.Host("a", from: "a").serialize((), into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
