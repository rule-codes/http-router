#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
    import Amazon_Event_Stream
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IETF_RFC_9110
    import JSON
    import Standard_Library_Extensions_Test_Support
    import Testing
    import XML

    @Suite(.hang)
    struct `HTTP.Reply.Stream.Reader Tests` {
        typealias Streaming = `HTTP.Streaming Tests`

        static func read(_ stream: HTTP.Reply.Stream, _ text: String) async -> (parts: [JSON], failure: Tape.Failure?) {
            await Tape.json(stream, over: Tape.Reel(Streaming.bytes(text)))
        }
    }

    extension `HTTP.Reply.Stream.Reader Tests` {

        @Test
        func `the data of a named event is JSON where it parses, else text, and its name is message where none is given`() async {
            let read = await Self.read(.init(.named), "event: a\ndata: {\"b\":1}\n\ndata: c d\n\n")

            #expect(read.parts == [["event": "a", "data": ["b": 1]], ["event": "message", "data": "c d"]])
            #expect(read.failure == nil)
        }

        @Test(arguments: ["busy", "{\"b\":1}", "{\"error\":null}"])
        func `an event named error is the refusal, whatever its data is`(data: String) async {
            for framing in [HTTP.Reply.Stream.Framing.events, .named, .text] {
                #expect(await Self.read(.init(framing), "event: error\ndata: \(data)\n\n").failure == .refused(nil, data))
            }
        }

        @Test
        func `a part whose error is null is a part`() async {
            let read = await Self.read(.init(.lines), "{\"error\":null}\n")

            #expect(read.parts == [["error": .null]])
            #expect(read.failure == nil)
        }

        @Test
        func `the part that ends the stream is the last, and only its own value ends it`() async {
            let read = await Self.read(.init(.lines, end: .part("a", [1, 2])), "{\"a\":3}\n{\"b\":1}\n{\"a\":2}\n{\"a\":1}\n")

            #expect(read.parts == [["a": 3], ["b": 1], ["a": 2]])
            #expect(read.failure == nil)
        }

        @Test(arguments: ["event: end", "event: end\n\n"], [HTTP.Reply.Stream.Framing.named, .text])
        func `an event without data ends the stream where its name is the last, and is no part`(last: String, framing: HTTP.Reply.Stream.Framing) async {
            let stream = HTTP.Reply.Stream(framing, end: .part("event", ["end"]))
            let read = await Self.read(stream, "event: a\ndata: b\n\nevent: a\n\nid: 1\n\n\(last)")

            #expect(read.parts == [["event": "a", "data": "b"]])
            #expect(read.failure == nil)
        }

        @Test
        func `an event without data of another name does not end the stream`() async {
            let read = await Self.read(.init(.named, end: .part("event", ["end"])), "event: a\n\n")

            #expect(read.parts.isEmpty)
            #expect(read.failure == .unreachable)
        }

        @Test
        func `parts in XML are not read from events`() async {
            let read = await Tape.markup(.init(.events), over: Tape.Reel(Streaming.bytes("data: 1\n\n")))

            #expect(read.parts.isEmpty)
            #expect(read.failure == .unreadable(.malformed))
        }

        @Test
        func `the type of an exception reaches the refusal`() async throws {
            let exception = Amazon.EventStream.Event.exception("slow", payload: Streaming.bytes("wait"))
            let read = await Tape.json(.init(.messages()), over: Tape.Reel(try exception.message.bytes()))

            #expect(read.failure == .refused("slow", "wait"))
        }

        @Test
        func `a message that is no event is unreadable`() async throws {
            let read = await Tape.json(.init(.messages()), over: Tape.Reel(try Amazon.EventStream.Message().bytes()))

            #expect(read.failure == .unreadable(.malformed))
        }
    }

    extension `HTTP.Reply.Stream.Reader Tests` {

        @Test(arguments: [(nil, true), ("Text/Event-Stream; charset=utf-8", true), ("text/plain", false)])
        func `a reply is read as events where its type says so or says nothing`(type: String?, isRead: Bool) async {
            let read = await Tape.json(.init(.events), over: Tape.Reel(Streaming.bytes("data: 1\n\n"), type: type))

            #expect(read.parts == (isRead ? [1] : []))
            #expect(read.failure == (isRead ? nil : .unreadable(.malformed)))
        }

        @Test
        func `a request that is not answered is unreachable`() async {
            let read = await Tape.json(.init(.events), over: Tape.Reel { () throws(Tape.Reel.Lost) in throw Tape.Reel.Lost() })

            #expect(read.failure == .unreachable)
        }

        @Test
        func `a success without content is unreadable`() async {
            #expect(await Tape.json(.init(.events), over: Tape.Reel { .init(status: .ok) }).failure == .unreadable(.malformed))
        }

        @Test
        func `a refusal is read with its headers, with and without content`() async {
            let headers: HTTP.Message.Headers = [HTTP.Field(name: Tape.Failure.Refusal.type, value: .init(unchecked: "slow"))]
            let whole = Tape.Reel { .init(status: .internalServerError, headers: headers, content: Tape.Reel.chunks(["wa", "it"].map(Streaming.bytes))) }
            #expect(await Tape.json(.init(.events), over: whole).failure == .refused("slow", "wait"))
            #expect(await Tape.json(.init(.events), over: Tape.Reel { .init(status: .internalServerError) }).failure == .refused(nil, ""))
        }

        @Test
        func `a refusal that is cut is unreachable, and one of another status is unreadable`() async {
            let cut = Tape.Reel { .init(status: .internalServerError, content: Tape.Reel.chunks([Streaming.bytes("wa")], isLost: true)) }
            #expect(await Tape.json(.init(.events), over: cut).failure == .unreachable)
            #expect(await Tape.json(.init(.events), over: Tape.Reel { .init(status: .notFound) }).failure == .unreadable(.mismatch))
        }
    }

    extension `HTTP.Reply.Stream.Reader Tests` {

        static func record(
            _ chunks: [String],
            type: String = "audio/mpeg",
            isLost: Bool = false
        ) async throws -> (parts: [[Byte]], failure: Radio.Failure?) {
            let wire = Streaming.Wire(type: type, chunks: chunks.map(Streaming.bytes), isLost: isLost)
            return await Streaming.read(try await Radio.API(over: wire).record(.init(tune: "a")))
        }

        @Test
        func `each chunk is a part as it arrives, and an empty one is none`() async throws {
            let read = try await Self.record(["ID3", "", "\n\ndata: [DONE]\n"])

            #expect(read.parts == [Streaming.bytes("ID3"), Streaming.bytes("\n\ndata: [DONE]\n")])
            #expect(read.failure == nil)
        }

        @Test
        func `another content type than the stated one is read all the same`() async throws {
            let read = try await Self.record(["ab"], type: "audio/basic")

            #expect(read.parts == [Streaming.bytes("ab")])
            #expect(read.failure == nil)
        }

        @Test
        func `a lost connection is unreachable, after the parts that came`() async throws {
            let read = try await Self.record(["ab"], isLost: true)

            #expect(read.parts == [Streaming.bytes("ab")])
            #expect(read.failure == .offline)
        }
    }
#endif
