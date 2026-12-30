#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
    import Amazon_Event_Stream
    import Async_Sequence
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IETF_RFC_9110
    import Testing
    import XML

    @Suite struct `HTTP.Reply.Stream.Framing Tests` {
        typealias Streaming = `HTTP.Streaming Tests`
        typealias Event = Amazon.EventStream.Event

        static let start = Event.event("start", payload: Streaming.bytes("{\"note\":\"a\"}"))
        static let photo = Event.event("photo", headers: [.init("number", .short(7))], payload: Streaming.bytes("raw"))

        static func bytes(_ events: [Event]) throws -> [Byte] { try events.flatMap { try $0.message.bytes() } }

        static func api(_ chunks: [[Byte]]) -> Dance.API {
            Dance.API(over: Streaming.Wire(type: "application/vnd.amazon.eventstream", chunks: chunks))
        }

        static func steps(_ bytes: [Byte]) async throws -> (parts: [Dance.Step], failure: Radio.Failure?) {
            await Streaming.read(try await api([bytes]).steps())
        }

        static let steps = [
            Dance.Step(start: .init(note: "a")), Dance.Step(photo: .init(body: "cmF3", number: 7)),
        ]
    }

    extension `HTTP.Reply.Stream.Framing Tests` {

        @Test
        func `messages are parts until the event that is the last, however the bytes are cut`() async throws {
            let initial = Event.event(Event.initialResponse, payload: Streaming.bytes("{}"))
            let bytes = try Self.bytes([initial, Self.start, Self.photo, Self.start])
            for chunks in [[bytes], bytes.map { [$0] }] {
                let read = await Streaming.read(try await Self.api(chunks).steps())
                #expect(read.parts == Self.steps)
                #expect(read.failure == nil)
            }
        }

        @Test
        func `messages that stop before their end, or within one, are cut`() async throws {
            let one = try Self.bytes([Self.start])
            for bytes in [one, one + one.dropLast()] {
                let read = try await Self.steps(bytes)
                #expect(read.parts == [Self.steps[0]])
                #expect(read.failure == .cut)
            }
            let turns = await Streaming.read(try await Self.api([Array(one.dropLast())]).turns())
            #expect(turns.failure == .cut)
        }

        @Test
        func `a wrong checksum throws after the parts before it`() async throws {
            var wrong = try Self.bytes([Self.start])
            wrong[wrong.count - 6] = Byte(bitPattern: 0)
            let read = try await Self.steps(try Self.bytes([Self.start]) + wrong)
            #expect(read.parts.count == 1)
            #expect(read.failure == .garbled)
        }

        @Test
        func `an exception and an error throw the vendor's refusal`() async throws {
            let exception = Event.exception("throttlingException", payload: Streaming.bytes("slow"))
            let refused = try await Self.steps(try Self.bytes([Self.start, exception]))
            #expect(refused.parts.count == 1)
            #expect(refused.failure == .refused(500, "slow"))
            let error = try Self.bytes([.error(code: "InternalError", message: "It broke.")])
            #expect(try await Self.steps(error).failure == .refused(500, #"{"message":"It broke."}"#))
            let turns = await Streaming.read(try await Self.api([error]).turns())
            #expect(turns.failure == .refused(500, "<Error><Code>InternalError</Code><Message>It broke.</Message></Error>"))
        }

        @Test
        func `an event whose payload is not what the part asks throws`() async throws {
            let wrong = Event.event("start", payload: Streaming.bytes("[1]"))
            #expect(try await Self.steps(try Self.bytes([wrong])).failure == .garbled)
        }

        @Test
        func `parts in XML stand in the element of their event`() async throws {
            let details = Event.event("Count", payload: Streaming.bytes("<Details>3</Details>"))
            let photo = Event.event("Photo", payload: Streaming.bytes("raw"))
            let read = await Streaming.read(try await Self.api([try Self.bytes([details, photo, .event("End")])]).turns())
            #expect(read.parts == [.init(count: "3"), .init(photo: "cmF3"), .init()])
            #expect(read.failure == nil)
        }

        @Test
        func `messages are written as the client reads them`() async throws {
            let turns = [Dance.Turn(photo: "cmF3"), .init(count: "3")]
            let dance = Dance.API(
                steps: { _ throws(Radio.Failure) in Async.Sequence.Witness(Self.steps) },
                turns: { _ throws(Radio.Failure) in Async.Sequence.Witness(turns) }
            )
            let client = Dance.API(sending: { (request: HTTP.Router.Request) async throws(Streaming.Lost) in await HTTP.answer(request, with: dance) })
            #expect(await Streaming.read(try await client.steps()).parts == Self.steps)
            #expect(await Streaming.read(try await client.turns()).parts == turns)
            let refusing = Dance.API(
                steps: { _ throws(Radio.Failure) in Async.Sequence.Witness { .init { () async throws(Radio.Failure) -> Dance.Step? in throw .refused(500, "busy") } } },
                turns: { _ throws(Radio.Failure) in Async.Sequence.Witness([]) }
            )
            let refused = Dance.API(sending: { (request: HTTP.Router.Request) async throws(Streaming.Lost) in await HTTP.answer(request, with: refusing) })
            #expect(await Streaming.read(try await refused.steps()).failure == .refused(500, "busy"))
        }

        static func photo(taken: Double) -> Dance.Step { Dance.Step(photo: .init(body: "cmF3", taken: taken)) }

        static func client(writing step: Dance.Step) -> Dance.API {
            let dance = Dance.API(
                steps: { _ throws(Radio.Failure) in Async.Sequence.Witness([step]) },
                turns: { _ throws(Radio.Failure) in Async.Sequence.Witness([]) }
            )
            return Dance.API(sending: { (request: HTTP.Router.Request) async throws(Streaming.Lost) in await HTTP.answer(request, with: dance) })
        }

        @Test(arguments: [1.5, -1.5, 0.001, 9_007_199_254_740.5])
        func `a header that is no whole number is written as a moment in milliseconds`(taken: Double) async throws {
            let step = Self.photo(taken: taken)
            let read = await Streaming.read(try await Self.client(writing: step).steps())
            #expect(read.parts == [step])
            #expect(read.failure == nil)
        }

        @Test(arguments: [1e300, -1e300, 9_223_372_036_854_775_807.0])
        func `a header whose milliseconds do not fit 64 bits cannot be written`(taken: Double) async throws {
            await #expect(throws: Radio.Failure.self) {
                _ = try await Self.client(writing: Self.photo(taken: taken)).steps()
            }
        }

        @Test
        func `parts in XML are written as their layouts say and read back`() async throws {
            let parts: [Echo.Part] = [
                .init(xml: .element("Said", children: [.element("speaker", text: "a"), .element("words", text: "hello")])),
                .init(xml: .element("Whole", children: [.element("speaker", text: "b"), .element("note", text: "c")])),
                .init(xml: .element("Empty", children: [])),
            ]
            let echo = Echo.API(heard: { _ throws(Radio.Failure) in Async.Sequence.Witness(parts) })
            let client = Echo.API(sending: { (request: HTTP.Router.Request) async throws(Streaming.Lost) in await HTTP.answer(request, with: echo) })

            let read = await Streaming.read(try await client.heard())

            #expect(read.failure == nil)
            let written = try read.parts.map { try $0.xml.serialize() }
            let stated = try parts.map { try $0.xml.serialize() }
            #expect(written == stated)
        }
    }
#endif
