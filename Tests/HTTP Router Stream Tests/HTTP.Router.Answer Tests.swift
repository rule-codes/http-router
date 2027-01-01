#if Stream && Interface && JSON && Multipart && Form
    import Async_Sequence
    import Byte
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IETF_RFC_9110
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `HTTP.Router.Answer Tests` {

        struct Served: HTTP.Transport {
            let radio: Radio.API

            func send(_ request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response {
                await HTTP.answer(request, with: radio)
            }

            func stream(_ request: HTTP.Router.Request) async throws(Never) -> HTTP.Message.Response<Async.Sequence.Witness<[Byte], HTTP.Router.Error>> {
                switch await HTTP.answer(streaming: request, with: radio) {
                case .left(let whole):
                    .init(
                        status: whole.status,
                        headers: whole.headers,
                        content: whole.content.map { content in Async.Sequence.Witness([content]) }
                    )

                case .right(let streamed): streamed
                }
            }
        }

        struct Station: Sendable {
            let beats: Async.Sequence.Witness<Radio.Beat, Radio.Failure>
            let sending: AsyncStream<Radio.Beat>.Continuation
            let ended: AsyncStream<Never>

            init() {
                let (source, sending) = AsyncStream<Radio.Beat>.makeStream()
                let (ended, ending) = AsyncStream<Never>.makeStream()
                sending.onTermination = { _ in ending.finish() }
                self.sending = sending
                self.ended = ended
                self.beats = Async.Sequence.Witness {
                    var iterator = source.makeAsyncIterator()
                    return .init { () async throws(Radio.Failure) -> Radio.Beat? in await iterator.next(isolation: #isolation) }
                }
            }

            var radio: Radio.API {
                let beats = beats
                return Radio.API(
                    playStream: { _ throws(Radio.Failure) in beats },
                    play: { _ throws(Radio.Failure) in .init(note: "whole") },
                    pull: { _ throws(Radio.Failure) in beats },
                    listen: { _ throws(Radio.Failure) in beats },
                    bars: { _ throws(Radio.Failure) in throw .refused(503, "closed") },
                    show: { _ throws(Radio.Failure) in
                        .init(status: .created, headers: .init(values: .init(host: "Ada", type: "text/event-stream")), body: beats)
                    },
                    signal: { _ throws(Radio.Failure) in throw .refused(404, "gone") },
                    record: { _ throws(Radio.Failure) in
                        Async.Sequence.Witness { .init { () async throws(Radio.Failure) -> [Byte]? in throw .offline } }
                    }
                )
            }

            var client: Radio.API { Radio.API(over: Served(radio: radio)) }
        }

        @Test
        func `each part reaches the client while the stream goes on`() async throws {
            let station = Station()
            var iterator = try await station.client.listen().makeAsyncIterator()
            for note in ["a", "b", "c"] {
                station.sending.yield(.init(note: note))
                #expect(try await iterator.next() == .init(note: note))
            }
        }

        @Test
        func `a typed failure after a part reaches the client as that failure, once, and never as an end`() async throws {
            let radio = Station().radio
            let failing = Radio.API(
                playStream: radio.playStream,
                play: radio.play,
                pull: radio.pull,
                listen: { _ throws(Radio.Failure) in
                    Async.Sequence.Witness {
                        var notes = ["a"][...]
                        return .init { () async throws(Radio.Failure) -> Radio.Beat? in
                            guard let note = notes.popFirst() else { throw .refused(500, "busy") }
                            return .init(note: note)
                        }
                    }
                },
                bars: radio.bars,
                show: radio.show,
                signal: radio.signal,
                record: radio.record
            )
            var iterator = try await Radio.API(over: Served(radio: failing)).listen().makeAsyncIterator()
            #expect(try await iterator.next() == .init(note: "a"))
            await #expect(throws: Radio.Failure.refused(500, "busy")) { try await iterator.next() }
            #expect(try await iterator.next() == nil)
        }

        @Test
        func `the status and the headers reach the client before any part is made`() async throws {
            let station = Station()
            let show = try await station.client.show()
            #expect(show.status == .created && show.headers.values.host == "Ada")
            station.sending.yield(.init(note: "a"))
            var iterator = show.body.makeAsyncIterator()
            #expect(try await iterator.next() == .init(note: "a"))
        }

        @Test
        func `a client that is cancelled ends the stream of the server`() async throws {
            let station = Station()
            let (first, reading) = AsyncStream<Never>.makeStream()
            let client = station.client
            let listener = Task {
                var heard: [Radio.Beat] = []
                for try await beat in try await client.listen() {
                    heard.append(beat)
                    reading.finish()
                }
                return heard
            }
            station.sending.yield(.init(note: "a"))
            for await _ in first {}
            listener.cancel()
            for await _ in station.ended {}
            #expect(try await listener.value == [.init(note: "a")])
        }

        @Test
        func `a failure before the stream is a refusal with its status`() async throws {
            let station = Station()
            let answer = await HTTP.answer(streaming: try Radio.API.router.request(for: .bars()), with: station.radio)
            #expect(answer.left?.status == HTTP.Status(503))
            await #expect(throws: Radio.Failure.refused(503, "closed")) { _ = try await station.client.bars() }
            await #expect(throws: Radio.Failure.refused(404, "gone")) { _ = try await station.client.signal() }
        }

        @Test
        func `an operation that does not stream is answered whole`() async throws {
            let radio = Station().radio
            let request = try Radio.API.router.request(for: .play(.init(tune: "a")))
            let answer = await HTTP.answer(streaming: request, with: radio)
            #expect(answer.left == (await HTTP.answer(request, with: radio)))
            #expect(answer.left?.status == .ok)
        }

        @Test
        func `a streaming operation asked for a whole response holds every part`() async throws {
            let station = Station()
            station.sending.yield(.init(note: "a"))
            station.sending.finish()
            let listened = try await Radio.API.Listen.response(to: .init(), with: station.radio)
            #expect(listened.status == .ok)
            #expect(String(decoding: (listened.content ?? []).map(\.bitPattern), as: UTF8.self).contains("\"a\""))
            let headed = Station()
            headed.sending.finish()
            let shown = try await Radio.API.Show.response(to: .init(), with: headed.radio)
            #expect(shown.status == .created)
        }

        @Test
        func `a failure that the framing cannot carry cuts the parts, and refuses the whole`() async throws {
            let radio = Station().radio
            let request = try Radio.API.router.request(for: .record(.init(tune: "a")))
            let answer = try #require(await HTTP.answer(streaming: request, with: radio).right)
            var iterator = try #require(answer.content).makeAsyncIterator()
            await #expect(throws: HTTP.Router.Error.unprintable) { try await iterator.next() }
            #expect(await HTTP.answer(request, with: radio).status == .internalServerError)
        }
    }
#endif
