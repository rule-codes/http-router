#if JSON
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    import Testing

    @Suite
    struct `HTTP.Reply.JSON Tests` {

        private func response(_ text: String?) -> HTTP.Router.Response {
            var response = HTTP.Router.Response(status: .ok)
            response.content = text.map { $0.utf8.map(Byte.init(bitPattern:)) }
            return response
        }

        @Test
        func `a reply is written as JSON in the place of what stood there, and read once`() throws {
            let reply = HTTP.Reply.JSON([String].coder)
            var written = response("old")
            written.headers.append(try HTTP.Field(name: "Content-Type", value: "text/plain"))
            try reply.serialize(["a"], into: &written)
            #expect(written.headers.map(\.description) == ["Content-Type: application/json"])
            #expect(written.content == response(#"["a"]"#).content)
            #expect(try reply.parse(&written) == ["a"])
            #expect(written.content == nil)
        }

        @Test(arguments: [nil, "", "<html>", #"{"a":1}"#] as [String?])
        func `a reply without content, or with content of another kind, is malformed`(text: String?) {
            var read = response(text)
            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Reply.JSON([String].coder).parse(&read) }
        }

        @Test
        func `a value its coder refuses is not written`() {
            let refusing = JSON.String().map(to: { $0 }, from: { (_: String) throws(JSON.Error) -> String in throw .unknown })
            var written = response("old")
            #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Reply.JSON(refusing).serialize("a", into: &written) }
            #expect(written.content == response("old").content)
        }
    }
#endif
