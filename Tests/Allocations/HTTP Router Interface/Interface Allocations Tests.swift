#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Interface
    import Operation
    import Parser
    import Serializer
    import Testing

    struct Chime: LosslessStringConvertible, Hashable, Sendable, HTTP.Reply.Coded {
        let description: Swift.String

        init(_ description: Swift.String) {
            self.description = description
        }

        struct Reply: Coding {
            typealias Input = HTTP.Router.Response
            typealias Output = Chime
            typealias Buffer = HTTP.Router.Response
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Chime {
                guard input.content != nil else { throw .malformed }
                input.content = nil
                return Chime("a")
            }

            func serialize(_ output: Chime, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                buffer.content = [Byte(bitPattern: 0x61)]
            }
        }

        static var reply: Reply { Reply() }
    }

    enum Denial: Swift.Error, Equatable, HTTP.Failure {
        case refused
        case offline
        case garbled

        struct Refusal: Coding {
            typealias Input = HTTP.Router.Response
            typealias Output = Denial
            typealias Buffer = HTTP.Router.Response
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Denial {
                guard input.status == .badRequest else { throw .mismatch }
                return .refused
            }

            func serialize(_ output: Denial, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                buffer.status = .badRequest
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { .offline }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .garbled }
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Bell: Bell.Interface, Sendable {
        protocol Interface {
            func ring(_ chime: Chime) async throws(Denial) -> Chime
            func hush() async throws(Denial)
            func listen() async throws(Denial) -> Chime
        }
    }

    extension Bell.Ring: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("ring")
            HTTP.Content<HTTP.Router.Request, Swift.String.Coder.Lossless<Chime>>(Swift.String.Coder.Lossless<Chime>())
        }
    }

    extension Bell.Hush: HTTP.Acknowledged {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("hush")
        }
    }

    extension Bell.Listen: HTTP.Streamed {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("listen")
        }

        static func output<Chunks: AsyncSequence & Sendable>(
            reading response: HTTP.Message.Response<Chunks>
        ) throws(Denial) -> Chime where Chunks.Element == [Byte] {
            guard response.status == .ok else { throw .refused }
            return Chime("a")
        }

        static func response(writing output: consuming Chime) async throws(HTTP.Router.Error) -> HTTP.Message.Response<HTTP.Stream<[Byte], HTTP.Router.Error>> {
            .init(status: .ok)
        }
    }

    extension Bell: HTTP.Interface {}

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Tower: Tower.Interface, Sendable {
        protocol Interface {
            var bell: Bell { get }
        }
    }

    extension Tower: HTTP.Interface {}

    private enum Fixture {
        static let elements = [1]

        static let stream = HTTP.Stream<Int, CancellationError>(Fixture.elements)

        static let bell = Bell(
            ring: { _ in Chime("a") },
            hush: { _ in },
            listen: { _ in Chime("a") }
        )

        static let tower = Tower(bell: Fixture.bell)

        static let sending = HTTP.Sending<Never> { request in await HTTP.answer(request, with: Fixture.bell) }

        static func call<List: HTTP.Router.Operations>(
            _ list: List.Type,
            reading request: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) -> List.Owner.Call {
            try List.call(strictly: &request)
        }

        static let ring: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("ring").serialize((), into: &request)
            } catch {
                fatalError("\(error)")
            }
            request.content = [Byte(bitPattern: 0x61)]
            return request
        }()

        static let hush: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .post, target: .asterisk)
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("hush").serialize((), into: &request)
            } catch {
                fatalError("\(error)")
            }
            return request
        }()

        static let listen: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .get, target: .asterisk)
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("listen").serialize((), into: &request)
            } catch {
                fatalError("\(error)")
            }
            return request
        }()

        static let single: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .get, target: .asterisk)
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("1").serialize((), into: &request)
            } catch {
                fatalError("\(error)")
            }
            return request
        }()

        static let numbered: HTTP.Router.Request = {
            var request = HTTP.Router.Request(method: .get, target: .asterisk)
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("1").serialize((), into: &request)
                try HTTP.Segment("2").serialize((), into: &request)
            } catch {
                fatalError("\(error)")
            }
            return request
        }()

        static let ringInput: Bell.Ring.Input = {
            var request = Fixture.ring
            do throws(HTTP.Router.Error) {
                return try Bell.Ring.route.parse(&request)
            } catch {
                fatalError("\(error)")
            }
        }()

        static let hushInput: Bell.Hush.Input = {
            var request = Fixture.hush
            do throws(HTTP.Router.Error) {
                return try Bell.Hush.route.parse(&request)
            } catch {
                fatalError("\(error)")
            }
        }()

        static let listenInput: Bell.Listen.Input = {
            var request = Fixture.listen
            do throws(HTTP.Router.Error) {
                return try Bell.Listen.route.parse(&request)
            } catch {
                fatalError("\(error)")
            }
        }()

        static let ringCall: Bell.Call = {
            var request = Fixture.ring
            do throws(HTTP.Router.Error) {
                return try HTTP.Router.Calls<Bell>().parse(&request)
            } catch {
                fatalError("\(error)")
            }
        }()

        static let towerCall: Tower.Call = {
            var request = Fixture.ring
            do throws(HTTP.Router.Error) {
                return try HTTP.Router.Calls<Tower>().parse(&request)
            } catch {
                fatalError("\(error)")
            }
        }()

        static let answered: HTTP.Router.Response = {
            var response = HTTP.Router.Response(status: .ok)
            response.content = [Byte(bitPattern: 0x61)]
            return response
        }()

        static var answer: HTTP.Reply.Answer<Chime.Reply, Denial.Refusal> { .init(Chime.reply, or: Denial.refusal) }
    }

    extension Allocations {
        @Test
        func `a stream keeps what it is made from in closures`() {
            Self.record("HTTP.Stream.init(_: [Element])", expected: 1) {
                Benchmark.consume(HTTP.Stream<Int, CancellationError>(Fixture.elements))
            }
            Self.record("HTTP.Stream.init(_:transform:)", expected: 1) {
                Benchmark.consume(HTTP.Stream<Int, CancellationError>(Fixture.stream) { error in error })
            }
            Self.record("HTTP.Stream.makeAsyncIterator()", expected: 2) {
                Benchmark.consume(Fixture.stream.makeAsyncIterator())
            }
        }

        @Test
        func `routes`() {
            Self.record("HTTP.Route.init(parse:serialize:)", expected: 0) {
                Benchmark.consume(
                    HTTP.Route<Swift.Void>(
                        parse: { _ throws(HTTP.Router.Error) in },
                        serialize: { _, _ throws(HTTP.Router.Error) in }
                    )
                )
            }
            Self.record("HTTP.Route.parse(_:)", expected: 2) {
                var input = Fixture.ring
                do {
                    Benchmark.consume(try Bell.Ring.route.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Route.serialize(_:into:)", expected: 3) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try Bell.Ring.route.serialize(Fixture.ringInput, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Route.Builder.buildExpression(_:)", expected: 0) {
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildExpression(HTTP.Method.post))
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildExpression(HTTP.Target.asterisk))
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildExpression(HTTP.Segment.End()))
            }
            Self.record("HTTP.Route.Builder.buildExpression(_: Swift.String)", expected: 1) {
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildExpression("a"))
            }
            Self.record("HTTP.Route.Builder.buildPartialBlock(first:)", expected: 0) {
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildPartialBlock(first: HTTP.Segment.End()))
            }
            Self.record("HTTP.Route.Builder.buildPartialBlock(accumulated:next:)", expected: 0) {
                let first = HTTP.Route<Bell.Hush.Input>.Builder.buildPartialBlock(first: HTTP.Segment.End())
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildPartialBlock(accumulated: first, next: HTTP.Segment.End()))
            }
            Self.record("HTTP.Route.Builder.buildFinalResult(_:)", expected: 1) {
                let parts = HTTP.Route<Bell.Hush.Input>.Builder.buildPartialBlock(first: HTTP.Segment.End())
                Benchmark.consume(HTTP.Route<Bell.Hush.Input>.Builder.buildFinalResult(parts))
            }
        }

        @Test
        func `composed parts`() {
            typealias Builder = HTTP.Route<Bell.Hush.Input>.Builder
            let leading = Builder.buildPartialBlock(first: HTTP.Segment.Value<Int>())
            let following = Builder.buildPartialBlock(accumulated: leading, next: HTTP.Segment.End())
            let appending = Builder.buildPartialBlock(accumulated: leading, next: HTTP.Segment.Value<Int>())
            Self.record("HTTP.Route.Builder.Leading.parse(_:)", expected: 1) {
                var input = Fixture.numbered
                do {
                    Benchmark.consume(try leading.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Route.Builder.Leading.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try leading.serialize(((), 1), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Route.Builder.Following.parse(_:)", expected: 0) {
                var input = Fixture.single
                do {
                    Benchmark.consume(try following.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Route.Builder.Following.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try following.serialize(((), 1), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Route.Builder.Appending.parse(_:)", expected: 1) {
                var input = Fixture.numbered
                do {
                    Benchmark.consume(try appending.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Route.Builder.Appending.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try appending.serialize((((), 1), 2), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `calls`() {
            Self.record("HTTP.Routable.router", expected: 0) {
                Benchmark.consume(Bell.router)
            }
            Self.record("HTTP.Router.Calls.init()", expected: 0) {
                Benchmark.consume(HTTP.Router.Calls<Bell>())
            }
            Self.record("HTTP.Router.Calls.parse(_:)", expected: 1) {
                var input = Fixture.ring
                do {
                    Benchmark.consume(try HTTP.Router.Calls<Bell>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Router.Calls.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try HTTP.Router.Calls<Bell>().serialize(Fixture.ringCall, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("Interface::Interface.Cons.call(strictly:)", expected: 2) {
                var input = Fixture.ring
                do {
                    Benchmark.consume(try Bell.Structure.Operations.call(strictly: &input))
                } catch {}
                var member = Fixture.ring
                do {
                    Benchmark.consume(try Tower.Structure.Members.call(strictly: &member))
                } catch {}
            }
            Self.record("Interface::Interface.Cons.request(for:into:)", expected: 4) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try Bell.Structure.Operations.request(for: Fixture.ringCall, into: &buffer))
                } catch {}
                var member = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try Tower.Structure.Members.request(for: Fixture.towerCall, into: &member))
                } catch {}
                Benchmark.consume(buffer)
                Benchmark.consume(member)
            }
            Self.record("Interface::Interface.Empty.call(strictly:)", expected: 0) {
                var input = Fixture.ring
                do {
                    Benchmark.consume(try Fixture.call(Tower.Structure.Operations.self, reading: &input))
                } catch {}
            }
            Self.record("Interface::Interface.Empty.request(for:into:)", expected: 0) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try Tower.Structure.Operations.request(for: Fixture.towerCall, into: &buffer))
                } catch {}
            }
            Self.record("Interface::Interface.Cons.functions(over:)", expected: 3) {
                Benchmark.consume(Bell.Structure.Operations.functions(over: Fixture.sending))
            }
            Self.record("Interface::Interface.Cons.children(over:)", expected: 6) {
                Benchmark.consume(Tower.Structure.Members.children(over: Fixture.sending))
            }
            Self.record("Interface::Interface.Empty.functions(over:)", expected: 0) {
                Benchmark.consume(Tower.Structure.Operations.functions(over: Fixture.sending))
            }
            Self.record("Interface::Interface.Empty.children(over:)", expected: 0) {
                Benchmark.consume(Bell.Structure.Members.children(over: Fixture.sending))
            }
            Self.record("HTTP.Interface.init(over:)", expected: 6) {
                Benchmark.consume(Bell(over: Fixture.sending))
            }
            Self.record("HTTP.Interface.init(sending:)", expected: 6) {
                Benchmark.consume(Bell(sending: { (_: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in .init(status: .ok) }))
            }
            Self.record("HTTP.Answered.function(over:)", expected: 1) {
                Benchmark.consume(Bell.Ring.function(over: Fixture.sending))
            }
            Self.record("HTTP.Law.reads(_:with:)", expected: 3) {
                do {
                    Benchmark.consume(try HTTP.Law.reads(Fixture.ringCall, with: HTTP.Router.Calls<Bell>()))
                } catch {}
            }
        }

        @Test
        func `a printed reply owns its content type and header fields`() {
            Self.record("HTTP.Reply.Octets.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Response.blank
                do {
                    try HTTP.Reply.Octets().serialize([], into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Text.serialize(_:into:)", expected: 2) {
                var buffer = HTTP.Router.Response.blank
                do {
                    try HTTP.Reply.Text().serialize("a", into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `replies`() {
            Self.record("HTTP.Reply.Ignored.init()", expected: 0) {
                Benchmark.consume(HTTP.Reply.Ignored())
            }
            Self.record("HTTP.Reply.Ignored.parse(_:)", expected: 0) {
                var input = Fixture.answered
                do {
                    Benchmark.consume(try HTTP.Reply.Ignored().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Ignored.serialize(_:into:)", expected: 0) {
                var buffer = HTTP.Router.Response(status: .ok)
                do {
                    Benchmark.consume(try HTTP.Reply.Ignored().serialize((), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Reply.Answer.init(_:or:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Answer(Chime.reply, or: Denial.refusal))
            }
            Self.record("HTTP.Reply.Answer.parse(_:)", expected: 0) {
                var input = Fixture.answered
                do {
                    Benchmark.consume(try Fixture.answer.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Answer.serialize(_:into:)", expected: 0) {
                var buffer = HTTP.Router.Response(status: .ok)
                do {
                    Benchmark.consume(try Fixture.answer.serialize(.right(Chime("a")), into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Operation.reply", expected: 0) {
                Benchmark.consume(Bell.Ring.reply)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `sending`() {
            Self.record("HTTP.Sending.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Sending<Never> { _ in .init(status: .ok) })
            }
            Self.record("HTTP.Sending.Whole.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Sending<Never>.Whole(nil))
            }
            Self.record("HTTP.Sending.Whole.makeAsyncIterator()", expected: 0) {
                Benchmark.consume(HTTP.Sending<Never>.Whole(nil).makeAsyncIterator())
            }
            Self.record("HTTP.Sending.Whole.Iterator.next(isolation:)", expected: 0) { () async in
                var iterator = HTTP.Sending<Never>.Whole([Byte(bitPattern: 0x61)]).makeAsyncIterator()
                Benchmark.consume(await iterator.next(isolation: nil))
            }
            Self.record("HTTP.Sending.send(_:)", expected: 4) { () async in
                Benchmark.consume(await Fixture.sending.send(Fixture.hush))
            }
            Self.record("HTTP.Sending.stream(_:)", expected: 4) { () async in
                Benchmark.consume(await Fixture.sending.stream(Fixture.hush))
            }
        }

        @Test
        func `answers`() {
            Self.record("HTTP.answer(_:with:)", expected: 4) { () async in
                Benchmark.consume(await HTTP.answer(Fixture.ring, with: Fixture.bell))
            }
            Self.record("HTTP.Interface.response(to:with:)", expected: 4) { () async in
                do {
                    Benchmark.consume(try await Bell.response(to: Fixture.ring, with: Fixture.bell))
                } catch {}
            }
            Self.record("Interface::Interface.Cons.answer(to:with:)", expected: 3) { () async in
                do {
                    Benchmark.consume(try await Bell.Structure.Operations.answer(to: Fixture.ring, with: Fixture.bell))
                } catch {}
            }
            Self.record("Interface::Interface.Cons.answer(to:in:)", expected: 4) { () async in
                do {
                    Benchmark.consume(try await Tower.Structure.Members.answer(to: Fixture.ring, in: Fixture.tower))
                } catch {}
            }
            Self.record("Interface::Interface.Empty.answer(to:with:)", expected: 0) { () async in
                do {
                    Benchmark.consume(try await Tower.Structure.Operations.answer(to: Fixture.ring, with: Fixture.tower))
                } catch {}
            }
            Self.record("Interface::Interface.Empty.answer(to:in:)", expected: 0) { () async in
                do {
                    Benchmark.consume(try await Bell.Structure.Members.answer(to: Fixture.ring, in: Fixture.bell))
                } catch {}
            }
            Self.record("HTTP.Operation.output(of:over:)", expected: 4) { () async in
                do {
                    Benchmark.consume(try await Bell.Ring.output(of: Fixture.ring, over: Fixture.sending))
                } catch {}
            }
            Self.record("HTTP.Operation.response(to:with:)", expected: 1) { () async in
                do {
                    Benchmark.consume(try await Bell.Ring.response(to: Fixture.ringInput, with: Fixture.bell))
                } catch {}
            }
            Self.record("HTTP.Acknowledged.output(of:over:)", expected: 5) { () async in
                do {
                    Benchmark.consume(try await Bell.Hush.output(of: Fixture.hush, over: Fixture.sending))
                } catch {}
            }
            Self.record("HTTP.Acknowledged.response(to:with:)", expected: 0) { () async in
                do {
                    Benchmark.consume(try await Bell.Hush.response(to: Fixture.hushInput, with: Fixture.bell))
                } catch {}
            }
            Self.record("HTTP.Streamed.output(of:over:)", expected: 5) { () async in
                do {
                    Benchmark.consume(try await Bell.Listen.output(of: Fixture.listen, over: Fixture.sending))
                } catch {}
            }
            Self.record("HTTP.Streamed.response(to:with:)", expected: 1) { () async in
                do {
                    Benchmark.consume(try await Bell.Listen.response(to: Fixture.listenInput, with: Fixture.bell))
                } catch {}
            }
            Self.record("HTTP.Answered.output(of:over:reading:)", expected: 4) { () async in
                do {
                    Benchmark.consume(try await Bell.Ring.output(of: Fixture.ring, over: Fixture.sending, reading: Fixture.answer))
                } catch {}
            }
            Self.record("HTTP.Answered.response(to:with:writing:)", expected: 0) { () async in
                do {
                    Benchmark.consume(try await Bell.Ring.response(to: Fixture.ringInput, with: Fixture.bell, writing: Fixture.answer))
                } catch {}
            }
            Self.record("HTTP.Law.answers(_:_:as:)", expected: 17) { () async in
                Benchmark.consume(await HTTP.Law.answers(Bell.Ring.self, Fixture.ringInput, as: Fixture.bell))
            }
            Self.record("HTTP.Law.answers(_:_:at:as:)", expected: 17) { () async in
                Benchmark.consume(await HTTP.Law.answers(Bell.Ring.self, Fixture.ringInput, at: .root, as: Fixture.bell))
            }
        }

        @Test
        func `a printed reply is read back`() {
            Self.record("HTTP.Reply.Octets.parse(_:)", expected: 0) {
                var input = Fixture.answered
                do {
                    Benchmark.consume(try HTTP.Reply.Octets().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Reply.Text.parse(_:)", expected: 1) {
                var input = Fixture.answered
                do {
                    Benchmark.consume(try HTTP.Reply.Text().parse(&input))
                } catch {}
            }
        }
    }
#endif
