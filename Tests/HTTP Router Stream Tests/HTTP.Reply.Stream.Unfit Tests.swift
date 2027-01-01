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
    import Interface
    import JSON
    import Standard_Library_Extensions_Test_Support
    import Testing
    import XML

    enum Crate {

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func raw() async throws(Tape.Failure) -> Async.Sequence.Witness<[Byte], Tape.Failure>
            }
        }
    }

    extension Crate.API.Raw: HTTP.Streaming {
        typealias Part = [Byte]

        static var stream: HTTP.Reply.Stream { .init(.messages()) }

        static var parts: HTTP.Reply.Stream.Parts<Part> { .bytes }
    }

    extension Crate.API: HTTP.Interface {}

    @Suite(.hang)
    struct `HTTP.Reply.Stream.Unfit Tests` {
        typealias Streaming = `HTTP.Streaming Tests`

        static let bytes = HTTP.Reply.Stream(.bytes(type: "audio", subtype: "mpeg"))
    }

    extension `HTTP.Reply.Stream.Unfit Tests` {

        @Test
        func `messages are not read as parts of raw bytes`() async throws {
            let message = try Amazon.EventStream.Event.event("e").message.bytes()
            var parts: [[Byte]] = []
            var failure: Tape.Failure?
            do throws(Tape.Failure) {
                var iterator = try await Crate.API(over: Tape.Reel(message)).raw().makeAsyncIterator()
                while let part = try await iterator.next() { parts.append(part) }
            } catch {
                failure = error
            }

            #expect(parts.isEmpty)
            #expect(failure == .unreadable(.malformed))
        }

        @Test
        func `a part of raw bytes is not written as a message`() async throws {
            let api = Crate.API(raw: { _ throws(Tape.Failure) in Tape.playing([Streaming.bytes("a")]) })

            let response = await HTTP.answer(try Crate.API.router.request(for: .raw()), with: api)

            #expect(response.status == .internalServerError)
        }

        @Test
        func `JSON parts are neither read from raw bytes nor written as them`() async throws {
            let read = await Tape.json(Self.bytes, over: Tape.Reel(Streaming.bytes("1")))

            #expect(read.parts.isEmpty)
            #expect(read.failure == .unreadable(.malformed))
            #expect(try await Tape.answer(.json(), as: Self.bytes, with: Tape.api(json: [1])).status == .internalServerError)
        }

        @Test
        func `a failure has no form among raw bytes`() async throws {
            let response = try await Tape.answer(.json(), as: Self.bytes, with: Tape.api(then: .refused(nil, "busy")))

            #expect(response.status == .internalServerError)
        }

        @Test
        func `an error whose text XML cannot hold is unreadable as XML`() async throws {
            let error = try Amazon.EventStream.Event.error(code: "slow", message: "\u{0}").message.bytes()
            let read = await Tape.markup(.init(.messages()), over: Tape.Reel(error))

            #expect(read.parts.isEmpty)
            #expect(read.failure == .unreadable(.unprintable))
        }

        @Test
        func `a layout whose header is no XML name reads no XML part`() async throws {
            let layout = HTTP.Reply.Stream.Layout(headers: ["a b"])
            let event = Amazon.EventStream.Event.event("e", headers: [.init("a b", .text("t"))])
            let read = await Tape.markup(.init(.messages(["e": layout])), over: Tape.Reel(try event.message.bytes()))

            #expect(read.parts.isEmpty)
            #expect(read.failure == .unreadable(.malformed))
        }

        @Test
        func `an event with an empty name is a message`() async {
            let read = await Tape.json(.init(.named), over: Tape.Reel(Streaming.bytes("event:\ndata: a\n\n")))

            #expect(read.parts == [["event": "message", "data": "a"]])
            #expect(read.failure == nil)
        }
    }
#endif
