#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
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
    import JSON_Macros
    import XML

    enum Dance {

        @Coded(keys: .snake, nulls: .omitted)
        struct Step: Hashable, Sendable {
            var start: Radio.Beat?
            var photo: Photo?
        }

        @Coded(keys: .snake, nulls: .omitted)
        struct Photo: Hashable, Sendable {
            var body: String
            var number: Int?
            var taken: Double?
        }

        struct Turn: Hashable, Sendable, XML.Coded {
            var photo: String?
            var count: String?

            static var markup: XML.Coder<Self> {
                let photos = XML.Member("Photo", XML.Coder<String?>.within("Body"))
                let counts = XML.Member("Count", XML.Coder<String?>.within("Details"))
                return .init(
                    read: { (xml: XML) throws(XML.Error) in
                        .init(photo: try photos.optional(in: xml).flatMap { $0 }, count: try counts.optional(in: xml).flatMap { $0 })
                    },
                    write: { (turn: Self, xml: inout XML) throws(XML.Error) in
                        if turn.photo != nil { try photos.write(turn.photo, into: &xml) }
                        if turn.count != nil { try counts.write(turn.count, into: &xml) }
                    }
                )
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func steps() async throws(Radio.Failure) -> Async.Sequence.Witness<Dance.Step, Radio.Failure>
                func turns() async throws(Radio.Failure) -> Async.Sequence.Witness<Dance.Turn, Radio.Failure>
            }
        }
    }

    extension XML.Coder where Output == String? {

        static func within(_ tag: XML.Tag) -> Self {
            let member = XML.Member(tag, String.markup)
            return .init(
                read: { (xml: XML) throws(XML.Error) in try member.optional(in: xml) },
                write: { (text: String?, xml: inout XML) throws(XML.Error) in try member.write(text, into: &xml) }
            )
        }
    }

    extension Dance.API.Steps: HTTP.Streaming {
        typealias Part = Dance.Step

        static var route: HTTP.Route<Input> {
            .get
            "steps"
        }

        static var stream: HTTP.Reply.Stream {
            .init(.messages(["photo": .init(payload: .bytes("body"), headers: ["number", "taken"])]), end: .part("event", ["photo"]))
        }
    }

    extension Dance.API.Turns: HTTP.Streaming {
        typealias Part = Dance.Turn

        static var route: HTTP.Route<Input> {
            .get
            "turns"
        }

        static var stream: HTTP.Reply.Stream {
            .init(.messages(["Photo": .init(payload: .bytes("Body")), "Count": .init(payload: .value("Details"))]))
        }

        static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Dance.Turn.markup) }
    }

    extension Dance.API: HTTP.Interface {}

    enum Echo {

        struct Part: Hashable, Sendable, XML.Coded {
            var xml: XML

            static var markup: XML.Coder<Self> {
                .init(
                    read: { (xml: XML) throws(XML.Error) in
                        guard let event = xml.children().first else { throw .empty }
                        return .init(xml: event)
                    },
                    write: { (part: Self, xml: inout XML) throws(XML.Error) in xml = .element("part", children: [part.xml]) }
                )
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func heard() async throws(Radio.Failure) -> Async.Sequence.Witness<Echo.Part, Radio.Failure>
            }
        }
    }

    extension Echo.API.Heard: HTTP.Streaming {
        typealias Part = Echo.Part

        static var route: HTTP.Route<Input> {
            .get
            "heard"
        }

        static var stream: HTTP.Reply.Stream {
            .init(
                .messages([
                    "Said": .init(payload: .text("words"), headers: ["speaker"]),
                    "Whole": .init(headers: ["speaker"]),
                    "Empty": .init(payload: .value("details")),
                ])
            )
        }

        static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Echo.Part.markup) }
    }

    extension Echo.API: HTTP.Interface {}
#endif
