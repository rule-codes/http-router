#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_3986
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Parser
    import Serializer
    import Testing

    private struct Denied: Swift.Error {}

    private struct Reason: Coding {
        typealias Input = ArraySlice<Byte>
        typealias Output = Denied
        typealias Buffer = [Byte]
        typealias Failure = Never
        typealias Body = Never

        func parse(_ input: inout ArraySlice<Byte>) -> Denied {
            input = input[input.endIndex...]
            return Denied()
        }

        func serialize(_ output: Denied, into buffer: inout [Byte]) {
            buffer.append(Byte(bitPattern: 0x78))
        }
    }

    private enum Fixture {
        static let empty = HTTP.Router.Response(status: .ok)

        static let redirected: HTTP.Router.Response = {
            var response = HTTP.Router.Response(status: .seeOther)
            response.headers.append(HTTP.Field(name: .location, value: .init(unchecked: "/?n=1")))
            return response
        }()

        static let ok: HTTP.Router.Response = {
            var response = HTTP.Router.Response(status: .ok)
            response.content = [Byte(bitPattern: 0x61)]
            return response
        }()

        static let refused: HTTP.Router.Response = {
            var response = HTTP.Router.Response(status: .badRequest)
            response.content = [Byte(bitPattern: 0x78)]
            return response
        }()

        typealias Success = HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Swift.String.Coder>>>

        typealias Refused = HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>

        static var success: Success { HTTP.ok(Swift.String.Coder()) }

        static var refusal: Refused { HTTP.badRequest(Reason()) }

        static var pair: HTTP.Reply.Pair<Success, Refused, Swift.String, Denied> { HTTP.Reply.Pair(Fixture.success, Fixture.refusal) }
    }

    private enum Stating {
        static let status = HTTP.Reply.Statuses<Int>([.ok: 1, .accepted: 2])

        static let optional = HTTP.Reply.Optional(Stating.status)

        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let carried = HTTP.Reply.Carried(Stating.status, Stating.status, page: { $0 })

        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let redirect = HTTP.Reply.Redirect(to: HTTP.Query.Field<Int>("n"))
    }

    extension Allocations {
        @Test
        func `reply makers`() {
            Self.record("HTTP.ok()", expected: 0) { Benchmark.consume(HTTP.ok()) }
            Self.record("HTTP.ok(_:)", expected: 0) { Benchmark.consume(HTTP.ok(Swift.String.Coder())) }
            Self.record("HTTP.created()", expected: 0) { Benchmark.consume(HTTP.created()) }
            Self.record("HTTP.created(_:)", expected: 0) { Benchmark.consume(HTTP.created(Swift.String.Coder())) }
            Self.record("HTTP.accepted()", expected: 0) { Benchmark.consume(HTTP.accepted()) }
            Self.record("HTTP.accepted(_:)", expected: 0) { Benchmark.consume(HTTP.accepted(Swift.String.Coder())) }
            Self.record("HTTP.noContent()", expected: 0) { Benchmark.consume(HTTP.noContent()) }
            Self.record("HTTP.success(_:)", expected: 0) { Benchmark.consume(HTTP.success(.ok)) }
            Self.record("HTTP.success(_:_:)", expected: 0) { Benchmark.consume(HTTP.success(.ok, Swift.String.Coder())) }
            Self.record("HTTP.refusal(_:_:)", expected: 0) { Benchmark.consume(HTTP.refusal(.badRequest, Reason())) }
            Self.record("HTTP.badRequest(_:)", expected: 0) { Benchmark.consume(HTTP.badRequest(Reason())) }
            Self.record("HTTP.unauthorized(_:)", expected: 0) { Benchmark.consume(HTTP.unauthorized(Reason())) }
            Self.record("HTTP.forbidden(_:)", expected: 0) { Benchmark.consume(HTTP.forbidden(Reason())) }
            Self.record("HTTP.notFound(_:)", expected: 0) { Benchmark.consume(HTTP.notFound(Reason())) }
            Self.record("HTTP.conflict(_:)", expected: 0) { Benchmark.consume(HTTP.conflict(Reason())) }
            Self.record("HTTP.unprocessableContent(_:)", expected: 0) {
                Benchmark.consume(HTTP.unprocessableContent(Reason()))
            }
            Self.record("HTTP.reply(_:)", expected: 0) {
                Benchmark.consume(
                    HTTP.reply {
                        HTTP.ok(Swift.String.Coder())
                        HTTP.badRequest(Reason())
                    }
                )
            }
        }

        @Test
        func `reply builder`() {
            Self.record("HTTP.Reply.Builder.buildExpression(_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Builder.buildExpression(HTTP.ok()))
            }
            Self.record("HTTP.Reply.Builder.buildPartialBlock(first:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Builder.buildPartialBlock(first: HTTP.ok()))
            }
            Self.record("HTTP.Reply.Builder.buildPartialBlock(accumulated:next:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Builder.buildPartialBlock(accumulated: Fixture.success, next: Fixture.refusal))
                Benchmark.consume(HTTP.Reply.Builder.buildPartialBlock(accumulated: Fixture.refusal, next: Fixture.success))
                Benchmark.consume(HTTP.Reply.Builder.buildPartialBlock(accumulated: HTTP.ok(), next: HTTP.created()))
            }
        }

        @Test
        func `reply coders`() {
            Self.record("HTTP.Reply.Empty.init()", expected: 0) { Benchmark.consume(HTTP.Reply.Empty()) }
            Self.record("HTTP.Reply.Empty.parse(_:)", expected: 0) {
                var input = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Reply.Empty().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Empty.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Reply.Empty().serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Status.init(_:_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Status(.ok, HTTP.Reply.Empty()))
            }
            Self.record("HTTP.Reply.Status.parse(_:)", expected: 1) {
                var input = Fixture.ok
                do {
                    Benchmark.consume(try HTTP.Reply.Status(.ok, HTTP.Content<HTTP.Router.Response, Swift.String.Coder>(Swift.String.Coder())).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Status.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try HTTP.Reply.Status(.ok, HTTP.Content<HTTP.Router.Response, Swift.String.Coder>(Swift.String.Coder())).serialize("a", into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Success.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Success(HTTP.Reply.Status(.ok, HTTP.Reply.Empty())))
            }
            Self.record("HTTP.Reply.Success.parse(_:)", expected: 1) {
                var input = Fixture.ok
                do {
                    Benchmark.consume(try Fixture.success.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Success.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try Fixture.success.serialize(.right("a"), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Refusal.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Refusal(HTTP.Reply.Status(.badRequest, HTTP.Content<HTTP.Router.Response, Reason>(Reason()))))
            }
            Self.record("HTTP.Reply.Refusal.parse(_:)", expected: 0) {
                var input = Fixture.refused
                do {
                    Benchmark.consume(try Fixture.refusal.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Refusal.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try Fixture.refusal.serialize(.left(Denied()), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Pair.init(_:_:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Pair(Fixture.success, Fixture.refusal))
            }
            Self.record("HTTP.Reply.Pair.parse(_:)", expected: 1) {
                var input = Fixture.ok
                do {
                    Benchmark.consume(try Fixture.pair.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Pair.serialize(_:into:)", expected: 1) {
                var buffer = Fixture.empty
                do {
                    Benchmark.consume(try Fixture.pair.serialize(.right("a"), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `responses`() {
            Self.record("HTTP.Message.Response.ok()", expected: 0) {
                Benchmark.consume(HTTP.Router.Response.ok())
            }
            Self.record("HTTP.Message.Response.ok(_:using:)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.Router.Response.ok("a", using: Swift.String.Coder()))
                } catch {}
            }
            Self.record("HTTP.Message.Response.badRequest(_:using:)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.Router.Response.badRequest("a", using: Swift.String.Coder()))
                } catch {}
            }
            Self.record("HTTP.Message.Response.init(_:_:using:)", expected: 1) {
                do {
                    Benchmark.consume(try HTTP.Router.Response(.ok, "a", using: Swift.String.Coder()))
                } catch {}
            }
            Self.record("HTTP.Message.Response.decoded(using:)", expected: 1) {
                do {
                    Benchmark.consume(try Fixture.ok.decoded(using: Swift.String.Coder()))
                } catch {}
            }
        }

        @Test
        func `stated statuses`() {
            Self.record("HTTP.Reply.Statuses.parse(_:)", expected: 0) {
                var input = Fixture.empty
                do {
                    Benchmark.consume(try Stating.status.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Statuses.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    try Stating.status.serialize(2, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Optional.parse(_:)", expected: 0) {
                var input = Fixture.empty
                do {
                    Benchmark.consume(try Stating.optional.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Optional.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    try Stating.optional.serialize(2, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Carried.parse(_:)", expected: 0) {
                var input = Fixture.empty
                do {
                    Benchmark.consume(try Stating.carried.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Carried.serialize(_:into:)", expected: 0) {
                var buffer = Fixture.empty
                do {
                    try Stating.carried.serialize(2, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Redirect.serialize(_:into:)", expected: 2) {
                var buffer = Fixture.empty
                do {
                    try Stating.redirect.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a redirect reads the page it points to`() {
            Self.record("HTTP.Reply.Redirect.parse(_:)", expected: 6) {
                var input = Fixture.redirected
                do {
                    Benchmark.consume(try Stating.redirect.parse(&input))
                } catch {}
            }
        }
    }
#endif
