#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
    import Amazon_Event_Stream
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
    struct `HTTP.Reply.Stream Tests` {
        typealias Streaming = `HTTP.Streaming Tests`

        static let beat: JSON = ["event": "beat", "data": ["a": 1]]
    }

    extension `HTTP.Reply.Stream Tests` {

        @Test(arguments: [
            (HTTP.Reply.Stream(.events), "text/event-stream", "data: {\"event\":\"beat\",\"data\":{\"a\":1}}\n\n"),
            (.init(.events, end: .word("[DONE]")), "text/event-stream", "data: {\"event\":\"beat\",\"data\":{\"a\":1}}\n\ndata: [DONE]\n\n"),
            (.init(.named), "text/event-stream", "event: beat\ndata: {\"a\":1}\n\n"),
            (.init(.lines), "application/x-ndjson", "{\"event\":\"beat\",\"data\":{\"a\":1}}\n"),
        ])
        func `a part is written in the form of its framing`(stream: HTTP.Reply.Stream, type: String, content: String) async throws {
            let response = try await Tape.answer(.json(), as: stream, with: Tape.api(json: [Self.beat]))

            #expect(response.status == .ok)
            #expect(response.headers[.contentType].map(\.text) == [type])
            #expect(Streaming.text(response.content) == content)
        }

        @Test
        func `the data of a text event is written as it is`() async throws {
            let response = try await Tape.answer(.json(), as: .init(.text), with: Tape.api(json: [["event": "a", "data": "1\n{"]]))

            #expect(Streaming.text(response.content) == "event: a\ndata: 1\ndata: {\n\n")
        }

        static let formless: [(stream: HTTP.Reply.Stream, part: JSON)] = [
            (.init(.named), ["data": 1]), (.init(.named), ["event": "a\nb", "data": 1]), (.init(.text), ["event": "a", "data": 1]),
        ]

        @Test(arguments: formless)
        func `a part that its framing has no form for is not written`(stream: HTTP.Reply.Stream, part: JSON) async throws {
            #expect(try await Tape.answer(.json(), as: stream, with: Tape.api(json: [part])).status == .internalServerError)
        }

        @Test
        func `a part without a JSON form is not written as an event`() async throws {
            let number = try await Tape.answer(.number(), as: .init(.events), with: Tape.api(number: [.nan]))
            #expect(number.status == .internalServerError)
            let markup = try await Tape.answer(.markup(), as: .init(.events), with: Tape.api(markup: [.element("a")]))
            #expect(markup.status == .internalServerError)
        }

        @Test(arguments: [
            (HTTP.Reply.Stream(.events), Tape.Failure.refused(nil, "busy"), "data: 1\n\nevent: error\ndata: busy\n\n"),
            (.init(.events), .refused(nil, ""), "data: 1\n\nevent: error\ndata:\n\n"),
            (.init(.lines), .refused(nil, "{\"error\":1}"), "1\n{\"error\":1}\n"),
        ])
        func `a failure is written after the parts before it`(stream: HTTP.Reply.Stream, failure: Tape.Failure, content: String) async throws {
            let response = try await Tape.answer(.json(), as: stream, with: Tape.api(json: [1], then: failure))

            #expect(Streaming.text(response.content) == content)
        }

        @Test(arguments: [(HTTP.Reply.Stream(.lines), Tape.Failure.refused(nil, "")), (.init(.events), .unreachable)])
        func `a failure that has no form is not written`(stream: HTTP.Reply.Stream, failure: Tape.Failure) async throws {
            #expect(try await Tape.answer(.json(), as: stream, with: Tape.api(then: failure)).status == .internalServerError)
        }

        @Test(arguments: [("slow", "slow", "wait"), (nil, "error", "wait"), ("slow", "slow", "")])
        func `a failure of messages is an exception of its type`(type: String?, name: String, text: String) async throws {
            let response = try await Tape.answer(.json(), as: .init(.messages()), with: Tape.api(then: .refused(type, text)))

            #expect(response.headers[.contentType].map(\.text) == ["application/vnd.amazon.eventstream"])
            #expect(try response.content == Amazon.EventStream.Event.exception(name, payload: Streaming.bytes(text)).message.bytes())
        }
    }

    extension `HTTP.Reply.Stream Tests` {

        @Test
        func `a refusal before the first part is the answer`() async throws {
            let api = Tape.API(
                json: { _ throws(Tape.Failure) in throw .refused("slow", "wait") },
                markup: { _ throws(Tape.Failure) in throw .unreachable },
                number: { _ throws(Tape.Failure) in throw .unreachable },
                headed: { _ throws(Tape.Failure) in throw .refused(nil, "gone") }
            )

            let json = try await Tape.answer(.json(), as: .init(.events), with: api)
            #expect(json.status == .internalServerError)
            #expect(json.headers[Tape.Failure.Refusal.type].map(\.text) == ["slow"])
            #expect(Streaming.text(json.content) == "wait")
            #expect(Streaming.text(try await Tape.answer(.headed(), as: .init(.events), with: api).content) == "gone")
        }

        @Test
        func `a headed answer has its own status and the type of its stream`() async throws {
            let response = try await Tape.answer(.headed(), as: .init(.lines), with: Tape.api(json: [1], status: .accepted))

            #expect(response.status == .accepted)
            #expect(response.headers[.contentType].map(\.text) == ["application/x-ndjson"])
            #expect(Streaming.text(response.content) == "1\n")
        }

        @Test
        func `a headed answer whose status is no success is not written`() async throws {
            #expect(try await Tape.answer(.headed(), as: .init(.lines), with: Tape.api(status: .notFound)).status == .internalServerError)
        }
    }
#endif
