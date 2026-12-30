#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
    import Async_Sequence
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IETF_RFC_9110
    import Interface
    import JSON
    import XML

    enum Tape {

        @TaskLocal static var stream = HTTP.Reply.Stream(.events)

        enum Failure: Swift.Error, Hashable, Sendable {
            case refused(String?, String)
            case unreachable
            case unreadable(HTTP.Router.Error)
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func json() async throws(Tape.Failure) -> Async.Sequence.Witness<JSON, Tape.Failure>
                func markup() async throws(Tape.Failure) -> Async.Sequence.Witness<XML, Tape.Failure>
                func number() async throws(Tape.Failure) -> Async.Sequence.Witness<Double, Tape.Failure>
                func headed() async throws(Tape.Failure) -> HTTP.Reply.Message<HTTP.Reply.Nothing, Async.Sequence.Witness<JSON, Tape.Failure>>
            }
        }
    }

    extension Tape.Failure: HTTP.Failure {

        struct Refusal: Coding {
            typealias Input = HTTP.Router.Response
            typealias Output = Tape.Failure
            typealias Buffer = HTTP.Router.Response
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            static let type = HTTP.Field.Name(unchecked: "x-amzn-errortype")

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Tape.Failure {
                guard input.status.isServerError else { throw .mismatch }
                return .refused(input.headers[Self.type].first?.text, `HTTP.Streaming Tests`.text(input.content))
            }

            func serialize(_ output: Tape.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                guard case .refused(let type, let text) = output else { throw .unprintable }
                buffer.status = .internalServerError
                if let type { buffer.headers.append(HTTP.Field(name: Self.type, value: .init(unchecked: type))) }
                buffer.content = text.isEmpty ? nil : `HTTP.Streaming Tests`.bytes(text)
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }
    }

    extension Tape.API.Json: HTTP.Streaming {
        typealias Part = JSON

        static var stream: HTTP.Reply.Stream { Tape.stream }
    }

    extension Tape.API.Markup: HTTP.Streaming {
        typealias Part = XML

        static var stream: HTTP.Reply.Stream { Tape.stream }

        static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(XML.markup) }
    }

    extension Tape.API.Number: HTTP.Streaming {
        typealias Part = Double

        static var stream: HTTP.Reply.Stream { Tape.stream }
    }

    extension Tape.API.Headed: HTTP.Headed {
        typealias Part = JSON

        static var stream: HTTP.Reply.Stream { Tape.stream }

        static var headers: HTTP.Reply.Nothing { .init() }
    }

    extension Tape.API: HTTP.Interface {}

    extension Tape {

        struct Reel: HTTP.Transport {
            typealias Chunks = AsyncThrowingStream<[Byte], any Swift.Error>

            struct Lost: Swift.Error {}

            let respond: @Sendable () throws(Lost) -> HTTP.Message.Response<Chunks>

            init(_ respond: @escaping @Sendable () throws(Lost) -> HTTP.Message.Response<Chunks>) { self.respond = respond }

            init(_ content: [Byte], type: String? = nil) {
                self.init {
                    .init(
                        status: .ok,
                        headers: .init(type.map { [HTTP.Field(name: .contentType, value: .init(unchecked: $0))] } ?? []),
                        content: Self.chunks([content])
                    )
                }
            }

            static func chunks(_ chunks: [[Byte]], isLost: Bool = false) -> Chunks {
                Chunks { continuation in
                    for chunk in chunks { continuation.yield(chunk) }
                    continuation.finish(throwing: isLost ? Lost() : nil)
                }
            }

            func send(_ request: HTTP.Router.Request) async throws(Lost) -> HTTP.Router.Response { throw Lost() }

            func stream(_ request: HTTP.Router.Request) async throws(Lost) -> HTTP.Message.Response<Chunks> { try respond() }
        }

        static func playing<Part: Sendable>(_ parts: [Part], then failure: Failure? = nil) -> Async.Sequence.Witness<Part, Failure> {
            Async.Sequence.Witness {
                var rest = parts[...]
                return .init { () async throws(Failure) -> Part? in
                    if let part = rest.popFirst() { return part }
                    if let failure { throw failure }
                    return nil
                }
            }
        }

        static func api(
            json: [JSON] = [],
            markup: [XML] = [],
            number: [Double] = [],
            status: HTTP.Status = .ok,
            then failure: Failure? = nil
        ) -> API {
            API(
                json: { _ throws(Failure) in playing(json, then: failure) },
                markup: { _ throws(Failure) in playing(markup, then: failure) },
                number: { _ throws(Failure) in playing(number, then: failure) },
                headed: { _ throws(Failure) in .init(status: status, body: playing(json, then: failure)) }
            )
        }

        static func answer(_ call: API.Call, as stream: HTTP.Reply.Stream, with api: API) async throws -> HTTP.Router.Response {
            let request = try API.router.request(for: call)
            return await $stream.withValue(stream) { await HTTP.answer(request, with: api) }
        }

        static func read<Part: Sendable>(
            _ stream: HTTP.Reply.Stream,
            over reel: Reel,
            _ call: @Sendable (API) async throws(Failure) -> Async.Sequence.Witness<Part, Failure>
        ) async -> (parts: [Part], failure: Failure?) {
            await $stream.withValue(stream) {
                var parts: [Part] = []
                do throws(Failure) {
                    var iterator = try await call(API(over: reel)).makeAsyncIterator()
                    while let part = try await iterator.next() { parts.append(part) }
                    return (parts, nil)
                } catch {
                    return (parts, error)
                }
            }
        }

        static func json(_ stream: HTTP.Reply.Stream, over reel: Reel) async -> (parts: [JSON], failure: Failure?) {
            await read(stream, over: reel) { (api: API) async throws(Failure) in try await api.json() }
        }

        static func markup(_ stream: HTTP.Reply.Stream, over reel: Reel) async -> (parts: [XML], failure: Failure?) {
            await read(stream, over: reel) { (api: API) async throws(Failure) in try await api.markup() }
        }
    }
#endif
