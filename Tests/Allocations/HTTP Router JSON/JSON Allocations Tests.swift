#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Interface
    import JSON
    import Testing

    enum Color: Swift.String, Sendable, JSON.Coded {
        case red
    }

    enum Smudge: Swift.Error, HTTP.Failure {
        case smudged

        struct Refusal: Coding {
            typealias Input = HTTP.Router.Response
            typealias Output = Smudge
            typealias Buffer = HTTP.Router.Response
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Smudge {
                guard input.status == .badRequest else { throw .mismatch }
                return .smudged
            }

            func serialize(_ output: Smudge, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                buffer.status = .badRequest
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { .smudged }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .smudged }
    }

    @Interface
    struct Easel: Easel.Interface, Sendable {
        protocol Interface {
            func paint() async throws(Smudge) -> Color
        }
    }

    extension Easel.Paint: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("paint")
        }
    }

    private enum Fixture {
        static let quoted: [Byte] = Array("\"a\"".utf8).map(Byte.init(bitPattern:))

        static let response: HTTP.Router.Response = {
            var response = HTTP.Router.Response(status: .ok)
            response.content = Fixture.quoted
            return response
        }()
    }

    extension Allocations {
        @Test
        func `JSON bodies`() {
            Self.record("HTTP.Body.JSON.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Body.JSON(JSON.String()))
            }
            Self.record("HTTP.Body.JSON.contentType", expected: 0) {
                Benchmark.consume(HTTP.Body.JSON<JSON.String>.contentType)
            }
            Self.record("HTTP.Body.JSON.parse(_:)", expected: 0) {
                var input = Fixture.quoted
                do {
                    Benchmark.consume(try HTTP.Body.JSON(JSON.String()).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.JSON.serialize(_:into:)", expected: 3) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try HTTP.Body.JSON(JSON.String()).serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.json(_:)", expected: 0) {
                Benchmark.consume(HTTP.Body.json(Color.self))
            }
            Self.record("HTTP.Body.json(_:type:subtype:)", expected: 0) {
                Benchmark.consume(HTTP.Body.json(Color.self, type: "application", subtype: "example+json"))
            }
            Self.record("HTTP.Body.json(_:marking:as:)", expected: 0) {
                Benchmark.consume(HTTP.Body.json(Color.self, marking: "kind", as: true))
            }
            Self.record("HTTP.Body.json(_:type:subtype:marking:as:)", expected: 0) {
                Benchmark.consume(HTTP.Body.json(Color.self, type: "application", subtype: "example+json", marking: "kind", as: true))
            }
        }

        @Test
        func `a marked body writes its object again with the mark in it`() {
            Self.record("HTTP.Body.JSON.Marked.serialize(_:into:)", expected: 9) {
                var buffer: JSON.String.Buffer = []
                do {
                    try HTTP.Body.JSON<[Swift.String: Int].Codec>.Marked([Swift.String: Int].coder, marking: "kind", as: true)
                        .serialize(["a": 1], into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `lines are gathered as text, turned into bytes and appended`() {
            Self.record("HTTP.Body.Lines.serialize(_:into:)", expected: 3) {
                var buffer: [Byte] = []
                do {
                    try HTTP.Body.Lines(JSON.String()).serialize(["a"], into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }
        @Test
        func `JSON replies`() {
            Self.record("HTTP.Operation.reply", expected: 0) {
                Benchmark.consume(Easel.Paint.reply)
            }
            Self.record("HTTP.Reply.JSON.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.JSON(JSON.String()))
            }
            Self.record("HTTP.Reply.JSON.parse(_:)", expected: 0) {
                var input = Fixture.response
                do {
                    Benchmark.consume(try HTTP.Reply.JSON(JSON.String()).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.JSON.serialize(_:into:)", expected: 4) {
                var buffer = HTTP.Router.Response(status: .ok)
                do {
                    Benchmark.consume(try HTTP.Reply.JSON(JSON.String()).serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `stated refusals`() {
            Self.record("HTTP.Reply.Stated.serialize(_:into:)", expected: 4) {
                var buffer = HTTP.Router.Response(status: .ok)
                do {
                    try HTTP.Reply.Stated(
                        JSON.String(),
                        reading: { _, _ in Smudge.smudged },
                        writing: { _ throws(HTTP.Router.Error) in (.badRequest, "a") }
                    ).serialize(.smudged, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a stated refusal reads its body`() {
            Self.record("HTTP.Reply.Stated.parse(_:)", expected: 1) {
                var input = HTTP.Router.Response(status: .badRequest)
                input.content = [0x22, 0x61, 0x22].map { Byte(bitPattern: $0) }
                do {
                    Benchmark.consume(
                        try HTTP.Reply.Stated(
                            JSON.String(),
                            reading: { _, _ in Smudge.smudged },
                            writing: { _ throws(HTTP.Router.Error) in (.badRequest, "a") }
                        ).parse(&input)
                    )
                } catch {}
            }
        }
    }
#endif
