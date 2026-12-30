#if Form && Interface && JSON
    import Byte
    import Coder_Macros
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Reply.Parts Tests` {

        struct Headers: HTTP.Header.Record, Hashable {

            @Form(arrays: .repeated)
            struct Values: Hashable, Sendable {
                @Named("Link")
                var link: String?
                @Named("X-Remaining")
                var remaining: Int?
            }

            var values: Values

            var prefixed: [String: [String: String]] = [:]

            static var names: [String] { ["Link", "X-Remaining"] }

            static var lists: [String] { [] }

            static var prefixes: [String] { ["X-Meta-"] }
        }

        enum Found: Hashable {
            case ok([String])
            case accepted(String)
            case noContent
        }

        private var parts: HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, Headers>, HTTP.Reply.JSON<[String].Codec>> {
            .init(HTTP.Header.reply(Headers.self), HTTP.Reply.JSON([String].coder))
        }

        private var cases: HTTP.Reply.Parts<HTTP.Reply.Nothing, HTTP.Reply.Cases<Found>> {
            .init(
                HTTP.Reply.Nothing(),
                HTTP.Reply.Cases(
                    reading: { (status: HTTP.Status, reply: inout HTTP.Router.Response) throws(HTTP.Router.Error) in
                        switch status.code {
                        case 200: .ok(try HTTP.Reply.JSON([String].coder).parse(&reply))
                        case 202: .accepted(try HTTP.Reply.JSON(String.coder).parse(&reply))
                        case 204: .noContent
                        default: throw .malformed
                        }
                    },
                    writing: { (value: Found, status: HTTP.Status, reply: inout HTTP.Router.Response) throws(HTTP.Router.Error) in
                        switch (value, status.code) {
                        case (.ok(let value), 200): try HTTP.Reply.JSON([String].coder).serialize(value, into: &reply)
                        case (.accepted(let value), 202): try HTTP.Reply.JSON(String.coder).serialize(value, into: &reply)
                        case (.noContent, 204): break
                        default: throw .unprintable
                        }
                    }
                )
            )
        }

        private func response(
            _ status: HTTP.Status,
            _ text: String? = nil,
            _ fields: [(String, String)] = []
        ) -> HTTP.Router.Response {
            var response = HTTP.Router.Response(status: status)
            for (name, value) in fields {
                response.headers.append(HTTP.Field(name: .init(unchecked: name), value: .init(unchecked: value)))
            }
            response.content = text.map { $0.utf8.map(Byte.init(bitPattern:)) }
            return response
        }

        @Test
        func `a reply gives its status, its headers and its body`() throws {
            var reply = response(.created, #"["a"]"#, [("link", "<2>"), ("X-Remaining", "7"), ("x-meta-Trace", "1")])
            let message = try parts.parse(&reply)
            #expect(message.status == .created)
            #expect(message.headers == Headers(values: .init(link: "<2>", remaining: 7), prefixed: ["X-Meta-": ["Trace": "1"]]))
            #expect(message.body == ["a"])
        }

        @Test
        func `an optional header that is absent is nil`() throws {
            var reply = response(.ok, "[]")
            #expect(try parts.parse(&reply).headers == Headers(values: .init()))
        }

        @Test
        func `a header sent twice is one value, its parts joined by a comma`() throws {
            var reply = response(.ok, "[]", [("Link", "<2>"), ("Link", "<9>")])
            #expect(try parts.parse(&reply).headers.values.link == "<2>, <9>")
        }

        @Test
        func `a written reply reads back`() throws {
            let message = HTTP.Reply.Message(status: .created, headers: Headers(values: .init(link: "<2>")), body: ["a"])
            var reply = HTTP.Router.Response.blank
            try parts.serialize(message, into: &reply)
            #expect(reply.status == .created)
            #expect(try parts.parse(&reply) == message)
        }

        @Test(
            arguments: [
                (200, #"["a"]"#, Found.ok(["a"])), (202, #""later""#, .accepted("later")), (204, nil, .noContent),
            ] as [(Int, String?, Found)]
        )
        func `each status gives its own body`(code: Int, text: String?, body: Found) throws {
            var reply = response(HTTP.Status(code), text)
            let message = try cases.parse(&reply)
            #expect(message == .init(status: HTTP.Status(code), body: body))
            var written = HTTP.Router.Response.blank
            try cases.serialize(message, into: &written)
            #expect(try cases.parse(&written) == message)
        }

        @Test
        func `a body that is not its status's own is not written`() {
            var written = HTTP.Router.Response.blank
            #expect(throws: HTTP.Router.Error.unprintable) {
                try cases.serialize(.init(status: .accepted, body: .noContent), into: &written)
            }
        }

        @Test
        func `a reply that is no success is malformed`() {
            var reply = response(.notModified)
            #expect(throws: HTTP.Router.Error.malformed) { try cases.parse(&reply) }
        }

        @Test
        func `the reply of a redirect gives its headers and is written back`() throws {
            let redirect = HTTP.Reply.Parts(HTTP.Header.reply(Headers.self), HTTP.Reply.Nothing(), redirects: true)
            var reply = response(.found, nil, [("Link", "<2>")])
            let message = try redirect.parse(&reply)
            #expect(message == .init(status: .found, headers: Headers(values: .init(link: "<2>")), body: .init()))
            var written = HTTP.Router.Response.blank
            try redirect.serialize(message, into: &written)
            #expect(try redirect.parse(&written) == message)
        }

        @Test
        func `a redirect a client has followed gives the body it led to, and a refusal is malformed`() throws {
            let redirect = HTTP.Reply.Parts(HTTP.Header.reply(Headers.self), HTTP.Reply.Followed(HTTP.Reply.Text()), redirects: true)
            var moved = response(.found, nil, [("Link", "<2>")])
            #expect(try redirect.parse(&moved) == .init(status: .found, headers: Headers(values: .init(link: "<2>")), body: nil))
            var followed = response(.ok, "line 1")
            let message = try redirect.parse(&followed)
            #expect(message == .init(status: .ok, headers: Headers(values: .init(link: nil)), body: "line 1"))
            var written = HTTP.Router.Response.blank
            try redirect.serialize(message, into: &written)
            #expect(try redirect.parse(&written) == message)
            var refused = response(.notFound)
            #expect(throws: HTTP.Router.Error.malformed) { try redirect.parse(&refused) }
        }

        @Test(arguments: [HTTP.Status.noContent, .resetContent])
        func `an optional body is absent where the status has none`(status: HTTP.Status) throws {
            var reply = response(status)
            #expect(try HTTP.Reply.Optional(HTTP.Reply.JSON([String].coder)).parse(&reply) == nil)
        }

        @Test(arguments: [nil, ""])
        func `an optional body is absent where a success holds none, and a refusal stays malformed`(_ content: String?) throws {
            let optional = HTTP.Reply.Optional(HTTP.Reply.JSON([String].coder))
            var bare = response(.ok, content)
            #expect(try optional.parse(&bare) == nil)
            var refused = response(.notFound, content)
            #expect(throws: HTTP.Router.Error.malformed) { try optional.parse(&refused) }
            var broken = response(.ok, "[")
            #expect(throws: HTTP.Router.Error.self) { try optional.parse(&broken) }
        }
    }
#endif
