#if Stream && Interface && JSON && AmazonEventStream && XML && Multipart && Form
    import Amazon_Event_Stream
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import IANA_Media_Types
    import IETF_RFC_9110
    import IETF_RFC_9562
    import JSON
    import Standard_Library_Extensions_Test_Support
    import Testing
    import XML

    @Suite(.hang)
    struct `HTTP.Reply.Stream.Layout Tests` {
        typealias Streaming = `HTTP.Streaming Tests`
        typealias Layout = HTTP.Reply.Stream.Layout
        typealias Event = Amazon.EventStream.Event
        typealias Header = Amazon.EventStream.Header

        static let headers: [Header] = [
            .init("flag", .flag(true)), .init("byte", .byte(-1)), .init("short", .short(2)), .init("integer", .integer(3)),
            .init("long", .long(4)), .init("bytes", .bytes(Streaming.bytes("raw"))), .init("text", .text("t")),
            .init("moment", .timestamp(milliseconds: 1500)),
        ]

        static func stream(_ layout: Layout) -> HTTP.Reply.Stream { .init(.messages(["e": layout])) }

        static func reel(_ event: Event) throws -> Tape.Reel { Tape.Reel(try event.message.bytes()) }

        static func json(_ layout: Layout, _ headers: [Header] = [], _ payload: String) async throws -> JSON? {
            let read = await Tape.json(stream(layout), over: try reel(.event("e", headers: headers, payload: Streaming.bytes(payload))))
            guard let part = read.parts.first else {
                #expect(read.failure == .unreadable(.malformed))
                return nil
            }
            return part["e"]
        }

        static func markup(_ layout: Layout, _ headers: [Header] = [], _ payload: String) async throws -> String? {
            let read = await Tape.markup(stream(layout), over: try reel(.event("e", headers: headers, payload: Streaming.bytes(payload))))
            guard let part = read.parts.first else {
                #expect(read.failure == .unreadable(.malformed))
                return nil
            }
            return try part["e"].serialize()
        }
    }

    extension `HTTP.Reply.Stream.Layout Tests` {

        @Test
        func `each header a layout names is a member of a JSON part, and one that is not there is left out`() async throws {
            let part = try await Self.json(.init(headers: Self.headers.map(\.name) + ["absent"]), Self.headers, "{\"rest\":1}")

            #expect(
                part?.serialize()
                    == #"{"flag":true,"byte":-1,"short":2,"integer":3,"long":4,"bytes":"cmF3","text":"t","moment":1.5,"rest":1}"#
            )
        }

        @Test
        func `each header a layout names is an element of an XML part, and one that is not there is left out`() async throws {
            let part = try await Self.markup(.init(headers: Self.headers.map(\.name) + ["absent"]), Self.headers, "<e><rest>1</rest></e>")

            #expect(
                part
                    == "<e><flag>true</flag><byte>-1</byte><short>2</short><integer>3</integer><long>4</long><bytes>cmF3</bytes>"
                    + "<text>t</text><moment>1.5</moment><rest>1</rest></e>"
            )
        }

        @Test
        func `an identifier in a header is its text`() async throws {
            let id = Header.Value.uuid(try .init((0..<16).map { UInt8($0) }))
            let text = "00010203-0405-0607-0809-0a0b0c0d0e0f"

            #expect(try await Self.json(.init(headers: ["id"]), [.init("id", id)], "")?.serialize().lowercased() == "{\"id\":\"\(text)\"}")
            #expect(try await Self.markup(.init(headers: ["id"]), [.init("id", id)], "")?.lowercased() == "<e><id>\(text)</id></e>")
        }

        @Test(arguments: [
            (Layout.Payload.whole, "{\"a\":1}", "{\"a\":1}"), (.whole, "", "{}"), (.value("v"), "[1]", "{\"v\":[1]}"),
            (.bytes("v"), "raw", "{\"v\":\"cmF3\"}"), (.text("v"), "raw", "{\"v\":\"raw\"}"),
        ])
        func `a payload is read into a JSON part as its layout says`(payload: Layout.Payload, content: String, part: String) async throws {
            #expect(try await Self.json(.init(payload: payload), [], content)?.serialize() == part)
        }

        @Test(arguments: [
            (Layout.Payload.whole, "<x><a>1</a></x>", "<e><a>1</a></e>"), (.value("v"), "<v>1</v>", "<e><v>1</v></e>"),
            (.bytes("v"), "raw", "<e><v>cmF3</v></e>"), (.text("v"), "raw", "<e><v>raw</v></e>"),
        ])
        func `a payload is read into an XML part as its layout says`(payload: Layout.Payload, content: String, part: String) async throws {
            #expect(try await Self.markup(.init(payload: payload), [], content) == part)
        }

        @Test(arguments: [Layout.Payload.whole, .value("v")])
        func `an empty payload adds nothing to an XML part`(payload: Layout.Payload) async throws {
            let bare = try await Self.markup(.init(payload: .whole), [], "<x></x>")

            #expect(try await Self.markup(.init(payload: payload), [], "") == bare)
        }

        @Test(arguments: [(Layout.Payload.whole, "[1]"), (.whole, "{"), (.value("v"), "{")])
        func `a payload that is not what the layout says is unreadable as JSON`(payload: Layout.Payload, content: String) async throws {
            #expect(try await Self.json(.init(payload: payload), [], content) == nil)
        }

        @Test(arguments: [Layout.Payload.whole, .value("v")])
        func `a payload that is no XML is unreadable as XML`(payload: Layout.Payload) async throws {
            #expect(try await Self.markup(.init(payload: payload), [], "<a>") == nil)
        }
    }

    extension `HTTP.Reply.Stream.Layout Tests` {

        static func written(_ part: JSON, _ layout: Layout) async throws -> HTTP.Router.Response {
            try await Tape.answer(.json(), as: stream(layout), with: Tape.api(json: [part]))
        }

        static func written(_ part: XML, _ layout: Layout) async throws -> HTTP.Router.Response {
            try await Tape.answer(.markup(), as: stream(layout), with: Tape.api(markup: [.element("part", children: [part])]))
        }

        @Test
        func `the headers a layout names are taken out of a JSON part, by the type of their value`() async throws {
            let part: JSON = ["flag": true, "text": "t", "long": 4, "moment": 1.5, "none": .null, "list": [1], "rest": 1]
            let names = ["flag", "text", "long", "moment", "none", "list"]
            let event = Event.event(
                "e",
                contentType: .json,
                headers: [
                    .init("flag", .flag(true)), .init("text", .text("t")), .init("long", .long(4)),
                    .init("moment", .timestamp(milliseconds: 1500)),
                ],
                payload: Streaming.bytes("{\"rest\":1}")
            )

            #expect(try await Self.written(["e": part], .init(headers: names)).content == event.message.bytes())
        }

        @Test
        func `the headers a layout names are taken out of an XML part as text`() async throws {
            let part = XML.element("e", children: [.element("a", text: "1"), .element("rest", text: "2")])
            let whole = Event.event(
                "e",
                contentType: .xml,
                headers: [.init("a", .text("1"))],
                payload: Streaming.bytes(try XML.element("e", children: [.element("rest", text: "2")]).serialize())
            )
            #expect(try await Self.written(part, .init(headers: ["a", "absent"])).content == whole.message.bytes())
            let bare = Event.event("e", headers: [.init("a", .text("1")), .init("rest", .text("2"))])
            #expect(try await Self.written(part, .init(headers: ["a", "rest"])).content == bare.message.bytes())
        }

        @Test
        func `a payload is written from a JSON part as its layout says`() async throws {
            let part: JSON = ["e": ["v": "cmF3", "w": [1]]]
            let forms: [(Layout.Payload, Event)] = [
                (.bytes("v"), .event("e", contentType: .octetStream, payload: Streaming.bytes("raw"))),
                (.bytes("absent"), .event("e", contentType: .octetStream)),
                (.text("v"), .event("e", contentType: .plain, payload: Streaming.bytes("cmF3"))),
                (.value("w"), .event("e", contentType: .json, payload: Streaming.bytes("[1]"))),
                (.whole, .event("e", contentType: .json, payload: Streaming.bytes("{\"v\":\"cmF3\",\"w\":[1]}"))),
            ]
            for (payload, event) in forms {
                #expect(try await Self.written(part, .init(payload: payload)).content == event.message.bytes(), "\(payload)")
            }
            let empty = Event.event("e", contentType: .json, payload: Streaming.bytes("{}"))
            #expect(try await Self.written(["e": 1], .init()).content == empty.message.bytes())
        }

        @Test
        func `a payload is written from an XML part as its layout says`() async throws {
            let part = XML.element("e", children: [.element("v", text: "cmF3")])
            let forms: [(Layout.Payload, Event)] = [
                (.bytes("v"), .event("e", contentType: .octetStream, payload: Streaming.bytes("raw"))),
                (.bytes("absent"), .event("e", contentType: .octetStream)),
                (.text("v"), .event("e", contentType: .plain, payload: Streaming.bytes("cmF3"))),
                (.text("absent"), .event("e", contentType: .plain)),
                (.value("v"), .event("e", contentType: .xml, payload: Streaming.bytes(try XML.element("v", text: "cmF3").serialize()))),
                (.value("absent"), .event("e")),
            ]
            for (payload, event) in forms {
                #expect(try await Self.written(part, .init(payload: payload)).content == event.message.bytes(), "\(payload)")
            }
        }

        @Test
        func `an event without a layout is written whole`() async throws {
            let json = try await Tape.answer(.json(), as: .init(.messages()), with: Tape.api(json: [["e": ["a": 1]]]))
            #expect(try json.content == Event.event("e", contentType: .json, payload: Streaming.bytes("{\"a\":1}")).message.bytes())
            let part = XML.element("e", children: [.element("a", text: "1")])
            let markup = try await Tape.answer(.markup(), as: .init(.messages()), with: Tape.api(markup: [.element("part", children: [part])]))
            #expect(try markup.content == Event.event("e", contentType: .xml, payload: Streaming.bytes(part.serialize())).message.bytes())
        }

        static let unfit: [(part: JSON, layout: Layout)] = [
            (["e": ["v": "no base64!"]], .init(payload: .bytes("v"))), (["e": ["v": 1]], .init(payload: .bytes("v"))),
            (["e": ["v": 1]], .init(payload: .text("v"))), (["e": ["v": 1]], .init(headers: ["v", "v"])), ([:], .init()), ([1], .init()),
        ]

        @Test(arguments: unfit)
        func `a JSON part that does not fit its layout, or names no event, is not written`(part: JSON, layout: Layout) async throws {
            #expect(try await Self.written(part, layout).status == .internalServerError)
        }

        @Test
        func `an XML part that does not fit its layout, or names no event, is not written`() async throws {
            let part = XML.element("e", children: [.element("v", text: "no base64!")])
            #expect(try await Self.written(part, .init(payload: .bytes("v"))).status == .internalServerError)
            let none = try await Tape.answer(.markup(), as: Self.stream(.init()), with: Tape.api(markup: [.element("part")]))
            #expect(none.status == .internalServerError)
        }
    }
#endif
