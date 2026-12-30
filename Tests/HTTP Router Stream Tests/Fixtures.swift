#if Stream && Interface && JSON && Multipart && Form
    import Async_Sequence
    import Byte
    import Coder
    import Coder_Macros
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Multipart
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros

    enum Radio {

        @Coded(keys: .snake, nulls: .omitted)
        struct Request: Hashable, Sendable {
            var tune: String
        }

        @Coded(keys: .snake, nulls: .omitted)
        struct Beat: Hashable, Sendable {
            var note: String
            var done: Bool?
        }

        @Coded(keys: .snake, nulls: .omitted)
        struct Bar: Hashable, Sendable {
            var event: String
            var data: Beat
        }

        struct Station: HTTP.Header.Record, Hashable {

            @Form(arrays: .repeated)
            struct Values: Hashable, Sendable {
                @Named("X-Host")
                var host: String?
                @Named("Content-Type")
                var type: String?
                @Named("X-Hertz")
                var hertz: Int?
            }

            var values: Values

            var prefixed: [String: [String: String]] = [:]

            static var names: [String] { ["X-Host", "Content-Type", "X-Hertz"] }

            static var lists: [String] { [] }

            static var prefixes: [String] { [] }
        }

        enum Failure: Swift.Error, Hashable, Sendable {
            case refused(Int, String)
            case cut
            case offline
            case garbled
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func playStream(_ request: Radio.Request) async throws(Radio.Failure) -> Async.Sequence.Witness<Radio.Beat, Radio.Failure>
                func play(_ request: Radio.Request) async throws(Radio.Failure) -> Radio.Beat
                func pull(_ request: Radio.Request) async throws(Radio.Failure) -> Async.Sequence.Witness<Radio.Beat, Radio.Failure>
                func listen() async throws(Radio.Failure) -> Async.Sequence.Witness<Radio.Beat, Radio.Failure>
                func bars() async throws(Radio.Failure) -> Async.Sequence.Witness<Radio.Bar, Radio.Failure>
                func show() async throws(Radio.Failure) -> HTTP.Reply.Message<Radio.Station, Async.Sequence.Witness<Radio.Beat, Radio.Failure>>
                func signal() async throws(Radio.Failure) -> HTTP.Reply.Message<HTTP.Reply.Nothing, Async.Sequence.Witness<Radio.Beat, Radio.Failure>>
                func record(_ request: Radio.Request) async throws(Radio.Failure) -> Async.Sequence.Witness<[Byte], Radio.Failure>
            }
        }
    }

    extension Radio.Failure: HTTP.Failure {

        struct Refusal: Coding {
            typealias Input = HTTP.Router.Response
            typealias Output = Radio.Failure
            typealias Buffer = HTTP.Router.Response
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Radio.Failure {
                guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
                let text = String(decoding: (input.content ?? []).map(\.bitPattern), as: UTF8.self)
                return .refused(input.status.code, text)
            }

            func serialize(_ output: Radio.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                guard case .refused(let code, let text) = output else { throw .unprintable }
                buffer.status = HTTP.Status(code)
                buffer.content = text.utf8.map(Byte.init(bitPattern:))
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { error is HTTP.Reply.Stream.Cut ? .cut : .offline }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .garbled }
    }

    extension Radio.API.PlayStream: HTTP.Streaming {
        typealias Part = Radio.Beat

        static var route: HTTP.Route<Input> {
            .post
            "play"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
            HTTP.Body.json(Radio.Request.self, marking: "stream", as: true)
        }

        static var stream: HTTP.Reply.Stream { .init(.events, end: .word("[DONE]")) }
    }

    extension Radio.API.Play: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            "play"
            HTTP.Body.json(Radio.Request.self, marking: "stream", as: false)
        }
    }

    extension Radio.API.Pull: HTTP.Streaming {
        typealias Part = Radio.Beat

        static var route: HTTP.Route<Input> {
            .post
            "pull"
            HTTP.Body.json(Radio.Request.self, marking: "stream", as: true)
        }

        static var stream: HTTP.Reply.Stream { .init(.lines, end: .part("done", [true])) }
    }

    extension Radio.API.Listen: HTTP.Streaming {
        typealias Part = Radio.Beat

        static var route: HTTP.Route<Input> {
            .get
            "listen"
        }

        static var stream: HTTP.Reply.Stream { .init(.events) }
    }

    extension Radio.API.Bars: HTTP.Streaming {
        typealias Part = Radio.Bar

        static var route: HTTP.Route<Input> {
            .get
            "bars"
        }

        static var stream: HTTP.Reply.Stream { .init(.named, end: .part("event", ["done"])) }
    }

    extension Radio.API.Show: HTTP.Headed {
        typealias Part = Radio.Beat

        static var route: HTTP.Route<Input> {
            .get
            "show"
        }

        static var stream: HTTP.Reply.Stream { .init(.events) }

        static var headers: HTTP.Header.Form<HTTP.Router.Response, Radio.Station> { HTTP.Header.reply(Radio.Station.self) }
    }

    extension Radio.API.Signal: HTTP.Headed {
        typealias Part = Radio.Beat

        static var route: HTTP.Route<Input> {
            .get
            "signal"
        }

        static var stream: HTTP.Reply.Stream { .init(.lines) }

        static var headers: HTTP.Reply.Nothing { .init() }
    }

    extension Radio.API.Record: HTTP.Streaming {
        typealias Part = [Byte]

        static var route: HTTP.Route<Input> {
            .post
            "record"
            HTTP.Body.json(Radio.Request.self)
        }

        static var stream: HTTP.Reply.Stream { .init(.bytes(type: "audio", subtype: "mpeg")) }

        static var parts: HTTP.Reply.Stream.Parts<Part> { .bytes }
    }

    extension Radio.API: HTTP.Interface {}

    struct Upload: Hashable, Sendable, HTTP.Body.Multipart.Upload {

        @Form
        struct Values: Hashable, Sendable {
            var title: String
        }

        var values: Values

        init(title: String) { values = .init(title: title) }

        init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) { self.values = values }

        var files: [String: [HTTP.Body.Multipart.File]] { [:] }
    }

    enum Relay {

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func fetch(_ address: IETF.RFC.`3986`.URI) async throws(Radio.Failure) -> Radio.Beat
                func tail(_ address: IETF.RFC.`3986`.URI) async throws(Radio.Failure) -> Async.Sequence.Witness<Radio.Bar, Radio.Failure>
                func words(_ address: IETF.RFC.`3986`.URI) async throws(Radio.Failure) -> Async.Sequence.Witness<Relay.Word, Radio.Failure>
            }
        }

        @Coded(keys: .snake, nulls: .omitted)
        struct Word: Hashable, Sendable {
            var event: String
            var data: String
        }
    }

    extension Relay.API.Fetch: HTTP.Operation {
        static var isAddressed: Bool { true }

        static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.Address()
        }

    }

    extension Relay.API.Tail: HTTP.Streaming {
        typealias Part = Radio.Bar

        static var isAddressed: Bool { true }

        static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.Address()
        }

        static var stream: HTTP.Reply.Stream { .init(.named, end: .part("event", ["done"])) }
    }

    extension Relay.API.Words: HTTP.Streaming {
        typealias Part = Relay.Word

        static var isAddressed: Bool { true }

        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.Address()
        }

        static var stream: HTTP.Reply.Stream { .init(.text, end: .part("event", ["done"])) }
    }

    extension Relay.API: HTTP.Interface {}
#endif
