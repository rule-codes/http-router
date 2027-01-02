#if Stream && Interface && JSON && Multipart && Form
    import Async_Sequence
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Multipart
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import HTTP_Router_Test_Support
    import IETF_RFC_3986
    import IETF_RFC_9110
    import JSON
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite struct `HTTP.Streaming Tests` {

        @Test
        func `a streamed and a headed answer are read as they are run`() async throws {
            let chunks = [Self.bytes("data: {\"note\":\"a\"}\n\n")]
            let radio = Radio.API(over: Wire(chunks: chunks, headers: [("X-Host", "h")]))

            #expect(try await HTTP.Router.Laws.streams(streaming: Radio.API.Listen.self, .init(), with: radio))
            #expect(try await HTTP.Router.Laws.heads(Radio.API.Show.self, .init(), with: radio))
        }
    }

    extension `HTTP.Streaming Tests` {

        struct Lost: Swift.Error {}

        actor Log {
            var requests: [HTTP.Router.Request] = []

            func add(_ request: HTTP.Router.Request) { requests.append(request) }
        }

        struct Wire: HTTP.Transport {
            var status = HTTP.Status.ok
            var type = "text/event-stream"
            var chunks: [[Byte]] = []
            var isLost = false
            var headers: [(String, String)] = []
            let log = Log()

            func send(_ request: HTTP.Router.Request) async throws(Lost) -> HTTP.Router.Response {
                await log.add(request)
                return .init(status: status, content: Array(chunks.joined()))
            }

            func stream(_ request: HTTP.Router.Request) async throws(Lost) -> HTTP.Message.Response<AsyncThrowingStream<[Byte], any Swift.Error>> {
                await log.add(request)
                let (chunks, isLost) = (chunks, isLost)
                let fields = ([("Content-Type", type)] + headers).map { HTTP.Field(name: .init(unchecked: $0.0), value: .init(unchecked: $0.1)) }
                return .init(
                    status: status,
                    headers: .init(fields),
                    content: AsyncThrowingStream { continuation in
                        for chunk in chunks { continuation.yield(chunk) }
                        continuation.finish(throwing: isLost ? Lost() : nil)
                    }
                )
            }
        }

        static func bytes(_ text: String) -> [Byte] { [Byte](utf8: text) }

        static func text(_ content: [Byte]?) -> String { String(decoding: content ?? [], as: UTF8.self) }

        static func read<Part>(_ stream: Async.Sequence.Witness<Part, Radio.Failure>) async -> (parts: [Part], failure: Radio.Failure?) {
            var parts: [Part] = []
            var iterator = stream.makeAsyncIterator()
            do throws(Radio.Failure) {
                while let part = try await iterator.next() { parts.append(part) }
                return (parts, nil)
            } catch {
                return (parts, error)
            }
        }

        static func play(_ chunks: [String], isLost: Bool = false) async throws -> (parts: [Radio.Beat], failure: Radio.Failure?) {
            await read(try await Radio.API(over: Wire(chunks: chunks.map(bytes), isLost: isLost)).playStream(.init(tune: "a")))
        }

        static func pull(_ chunks: [String]) async throws -> (parts: [Radio.Beat], failure: Radio.Failure?) {
            let wire = Wire(type: "application/x-ndjson", chunks: chunks.map(bytes))
            return await read(try await Radio.API(over: wire).pull(.init(tune: "a")))
        }
    }

    extension `HTTP.Streaming Tests` {

        @Test
        func `events are parts until the word that ends them, however the bytes are cut`() async throws {
            let text = ": hello\r\n\r\ndata: {\"note\":\"é\"}\n\nid: 1\ndata: {\"note\":\ndata: \"b\"}\n\ndata: [DONE]\n\ndata: {\"note\":\"late\"}\n\n"
            for chunks in [[Self.bytes(text)], Self.bytes(text).map { [$0] }] {
                let read = await Self.read(try await Radio.API(over: Wire(chunks: chunks)).playStream(.init(tune: "a")))
                #expect(read.parts.map(\.note) == ["é", "b"])
                #expect(read.failure == nil)
            }
        }

        @Test
        func `lines are parts until the one that says it is the last, with or without a line break after it`() async throws {
            let whole = try await Self.pull(["{\"note\":\"a\"}\n{\"no", "te\":\"b\"}\r\n\n", "{\"note\":\"c\",\"done\":true}"])
            #expect(whole.parts.map(\.note) == ["a", "b", "c"])
            #expect(whole.failure == nil)
            let more = try await Self.pull(["{\"note\":\"c\",\"done\":true}\n{\"note\":\"late\"}\n"])
            #expect(more.parts.map(\.note) == ["c"])
        }

        @Test(arguments: [["data: {\"note\":\"a\"}\n\n"], ["data: {\"note\":\"a\"}\n\ndata: {\"no"], ["data: {\"note\":\"a\"}\n\ndata: [DO"]])
        func `events that stop before their end are cut`(chunks: [String]) async throws {
            let read = try await Self.play(chunks)
            #expect(read.parts.map(\.note) == ["a"])
            #expect(read.failure == .cut)
        }

        @Test(arguments: [["{\"note\":\"a\"}\n"], ["{\"note\":\"a\"}\n{\"note\":"]])
        func `lines that stop before their end are cut`(chunks: [String]) async throws {
            let read = try await Self.pull(chunks)
            #expect(read.parts.map(\.note) == ["a"])
            #expect(read.failure == .cut)
        }

        @Test
        func `a stream without a stated end ends where the vendor closes it, and is cut within a part`() async throws {
            let part = Self.bytes("data: {\"note\":\"a\"}\n\n")
            let closed = await Self.read(try await Radio.API(over: Wire(chunks: [part])).listen())
            #expect(closed.parts.map(\.note) == ["a"])
            #expect(closed.failure == nil)
            let cut = await Self.read(try await Radio.API(over: Wire(chunks: [part, Self.bytes("data: {\"note\"")])).listen())
            #expect(cut.failure == .cut)
        }

        @Test
        func `a lost connection throws, once`() async throws {
            let read = try await Self.play(["data: {\"note\":\"a\"}\n\n"], isLost: true)
            #expect(read.parts.count == 1)
            #expect(read.failure == .offline)
            var iterator = try await Radio.API(over: Wire(isLost: true)).listen().makeAsyncIterator()
            await #expect(throws: Radio.Failure.offline) { try await iterator.next() }
            #expect(try await iterator.next() == nil)
        }

        @Test
        func `an error in the stream is the vendor's refusal`() async throws {
            let named = try await Self.play(["data: {\"note\":\"a\"}\n\nevent: error\ndata: busy\n\n"])
            #expect(named.parts.count == 1)
            #expect(named.failure == .refused(500, "busy"))
            let held = try await Self.play(["data: {\"error\":\"busy\"}\n\n"])
            #expect(held.failure == .refused(500, #"{"error":"busy"}"#))
            let line = try await Self.pull(["{\"error\":\"busy\"}\n"])
            #expect(line.failure == .refused(500, #"{"error":"busy"}"#))
        }

        @Test
        func `a part that does not parse throws`() async throws {
            #expect(try await Self.play(["data: {\"other\":1}\n\n"]).failure == .garbled)
            #expect(try await Self.play(["data: nonsense\n\ndata: [DONE]\n\n"]).failure == .garbled)
            #expect(try await Self.pull(["nonsense\n"]).failure == .garbled)
        }

        @Test
        func `a named event is a part with its name`() async throws {
            let wire = Wire(chunks: [Self.bytes("event: beat\ndata: {\"note\":\"a\"}\n\nevent: done\ndata: {\"note\":\"b\"}\n\n")])
            let read = await Self.read(try await Radio.API(over: wire).bars())
            #expect(read.parts == [.init(event: "beat", data: .init(note: "a")), .init(event: "done", data: .init(note: "b"))])
            #expect(read.failure == nil)
        }

        @Test
        func `a refused request throws from the call, with the whole body`() async throws {
            let wire = Wire(status: HTTP.Status(429), type: "application/json", chunks: ["slow ", "down"].map(Self.bytes))
            await #expect(throws: Radio.Failure.refused(429, "slow down")) {
                _ = try await Radio.API(over: wire).playStream(.init(tune: "a"))
            }
        }

        @Test
        func `a reply that is no event stream throws from the call`() async throws {
            let wire = Wire(type: "application/json", chunks: [Self.bytes("{}")])
            await #expect(throws: Radio.Failure.garbled) { _ = try await Radio.API(over: wire).playStream(.init(tune: "a")) }
        }

        @Test
        func `the request is sent once and says whether it streams`() async throws {
            let wire = Wire(chunks: [Self.bytes("data: [DONE]\n\n")])
            let stream = try await Radio.API(over: wire).playStream(.init(tune: "a"))
            _ = await Self.read(stream)
            _ = await Self.read(stream)
            let sent = await wire.log.requests
            #expect(sent.map { Self.text($0.content) } == [#"{"tune":"a","stream":true}"#])
            #expect(sent.first?.headers[.accept].first?.text == "text/event-stream")
            let whole = Wire(chunks: [Self.bytes("{\"note\":\"a\"}")])
            #expect(try await Radio.API(over: whole).play(.init(tune: "a")) == .init(note: "a"))
            #expect(await whole.log.requests.map { Self.text($0.content) } == [#"{"tune":"a","stream":false}"#])
        }

        @Test
        func `both forms of one address are told apart`() throws {
            let calls: [Radio.API.Call] = [.playStream(.init(tune: "a")), .play(.init(tune: "a"))]
            for call in calls { #expect(try Radio.API.router.call(for: try Radio.API.router.request(for: call)) == call) }
        }

        @Test
        func `an answer is written as the client reads it`() async throws {
            let beats = [Radio.Beat(note: "a\nb"), .init(note: "c", done: true)]
            let station = Radio.Station(values: .init(host: "Ada", type: "text/event-stream; a=b", hertz: 3))
            let radio = Radio.API(
                playStream: { _ throws(Radio.Failure) in Async.Sequence.Witness(beats) },
                play: { _ throws(Radio.Failure) in beats[0] },
                pull: { _ throws(Radio.Failure) in Async.Sequence.Witness(beats) },
                listen: { _ throws(Radio.Failure) in
                    Async.Sequence.Witness { .init { () async throws(Radio.Failure) -> Radio.Beat? in throw .refused(500, "busy") } }
                },
                bars: { _ throws(Radio.Failure) in Async.Sequence.Witness([.init(event: "done", data: beats[0])]) },
                show: { _ throws(Radio.Failure) in .init(status: .created, headers: station, body: Async.Sequence.Witness(beats)) },
                signal: { _ throws(Radio.Failure) in throw .refused(404, "gone") },
                record: { _ throws(Radio.Failure) in Async.Sequence.Witness([Self.bytes("ID3"), Self.bytes("!")]) }
            )
            let client = Radio.API(sending: { (request: HTTP.Router.Request) async throws(Lost) in await HTTP.answer(request, with: radio) })
            #expect(await Self.read(try await client.playStream(.init(tune: "a"))).parts == beats)
            #expect(await Self.read(try await client.pull(.init(tune: "a"))).parts == beats)
            #expect(await Self.read(try await client.bars()).parts.map(\.event) == ["done"])
            #expect(await Self.read(try await client.record(.init(tune: "a"))).parts == [Self.bytes("ID3!")])
            #expect(await Self.read(try await client.listen()).failure == .refused(500, "busy"))
            let show = try await client.show()
            #expect(show.status == .created && show.headers == station)
            #expect(await Self.read(show.body).parts == beats)
            await #expect(throws: Radio.Failure.refused(404, "gone")) { _ = try await client.signal() }
        }

        @Test
        func `the status and the headers are read before the first part, also where no part follows`() async throws {
            let lost = Wire(status: .accepted, isLost: true, headers: [("x-host", "Ada")])
            let show = try await Radio.API(over: lost).show()
            #expect(show.status == .accepted)
            #expect(show.headers == .init(values: .init(host: "Ada", type: "text/event-stream")))
            #expect(await Self.read(show.body).failure == .offline)

            let signal = try await Radio.API(over: Wire(status: .created, type: "", chunks: [Self.bytes("{\"note\":\"a\"}\n")])).signal()
            #expect(signal.status == .created)
            #expect(await Self.read(signal.body).parts == [.init(note: "a")])
        }

        @Test
        func `a header that does not fit its type, and a refusal, throw from the call`() async throws {
            await #expect(throws: Radio.Failure.garbled) { _ = try await Radio.API(over: Wire(headers: [("X-Hertz", "a")])).show() }
            await #expect(throws: Radio.Failure.refused(503, "no")) {
                _ = try await Radio.API(over: Wire(status: .init(503), chunks: [Self.bytes("no")])).show()
            }
        }

        @Test
        func `an upload carries the switch as a field and does not give it back`() throws {
            let body = HTTP.Body.multipart(Upload.self, marking: "stream", as: "true")
            var request = HTTP.Router.Request.blank
            try body.serialize(.init(title: "x"), into: &request)
            let sent = Self.text(request.content)
            #expect(sent.contains("name=\"stream\"") && sent.contains("\r\n\r\ntrue\r\n"))
            var other = request
            #expect(try body.parse(&request) == .init(title: "x"))
            #expect(throws: HTTP.Router.Error.self) {
                try HTTP.Body.multipart(Upload.self, marking: "stream", as: "false").parse(&other)
            }
        }
    }

    extension `HTTP.Streaming Tests` {

        static let elsewhere = IETF.RFC.`3986`.URI(unchecked: "https://relay.example/beats?key=1")

        @Test(.hang)
        func `an address that is an argument is where the request goes, whole and streamed`() async throws {
            let whole = Wire(chunks: [Self.bytes("{\"note\":\"a\"}")])
            #expect(try await Relay.API(over: whole).fetch(Self.elsewhere) == .init(note: "a"))
            #expect(await whole.log.requests.map(\.target) == [.resource(Self.elsewhere)])
            let parts = Wire(chunks: [Self.bytes("event: beat\ndata: {\"note\":\"b\"}\n\nevent: done\ndata: {\"note\":\"c\"}\n\n")])
            let read = await Self.read(try await Relay.API(over: parts).tail(Self.elsewhere))
            #expect(read.parts.map(\.data.note) == ["b", "c"])
            #expect(read.failure == nil)
            #expect(await parts.log.requests.map(\.target) == [.resource(Self.elsewhere)])
        }

        @Test(.hang)
        func `a stream of a given address that stops before its end throws`() async throws {
            let wire = Wire(chunks: [Self.bytes("event: beat\ndata: {\"note\":\"b\"}\n\n")])
            let read = await Self.read(try await Relay.API(over: wire).tail(Self.elsewhere))
            #expect(read.parts.count == 1)
            #expect(read.failure == .cut)
        }

        @Test(.hang)
        func `the data of a text event is text, whatever it looks like`() async throws {
            let text = "event: output\ndata: 12\n\nevent: output\ndata: {\"error\":1}\ndata:  x\n\nevent: done\ndata: {}\n\n"
            let read = await Self.read(try await Relay.API(over: Wire(chunks: [Self.bytes(text)])).words(Self.elsewhere))
            #expect(read.parts == [.init(event: "output", data: "12"), .init(event: "output", data: "{\"error\":1}\n x"), .init(event: "done", data: "{}")])
            #expect(read.failure == nil)
        }

        @Test(.hang)
        func `an error event of a text stream is the vendor's refusal, and a cut one throws`() async throws {
            let refused = Wire(chunks: [Self.bytes("event: error\ndata: busy now\n\n")])
            #expect(await Self.read(try await Relay.API(over: refused).words(Self.elsewhere)).failure == .refused(500, "busy now"))
            let cut = Wire(chunks: [Self.bytes("event: output\ndata: a\n\n")])
            let read = await Self.read(try await Relay.API(over: cut).words(Self.elsewhere))
            #expect(read.parts.map(\.data) == ["a"])
            #expect(read.failure == .cut)
        }

        @Test(.hang, arguments: ["/beats", "ftp://relay.example/beats", "urn:beats"])
        func `an address that names no host of the web is not sent`(text: String) async throws {
            let wire = Wire()
            await #expect(throws: Radio.Failure.garbled) {
                _ = try await Relay.API(over: wire).fetch(IETF.RFC.`3986`.URI(unchecked: text))
            }
            #expect(await wire.log.requests.isEmpty)
        }
    }
#endif
