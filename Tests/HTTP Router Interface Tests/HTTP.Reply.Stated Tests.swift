#if Interface && JSON
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    import Testing

    private struct Gone: Swift.Error, Equatable {
        let text: String?
        let status: HTTP.Status
    }

    @Suite
    struct `HTTP.Reply.Stated Tests` {

        private var stated: HTTP.Reply.Stated<[String].Codec, Gone> {
            .init(
                [String].coder,
                reading: { texts, status in Gone(text: texts?.first, status: status) },
                writing: { gone in (gone.status, gone.text.map { [$0] }) }
            )
        }

        private func response(_ status: HTTP.Status, _ text: String) -> HTTP.Router.Response {
            var response = HTTP.Router.Response(status: status)
            response.content = Swift.Array(text.utf8).map(Byte.init(bitPattern:))
            return response
        }

        @Test
        func `a refusal is read from its status and body, an unreadable body as none`() throws {
            var readable = response(.gone, #"["moved"]"#)
            #expect(try stated.parse(&readable) == Gone(text: "moved", status: .gone))
            #expect(readable.content == nil)
            var unreadable = response(.internalServerError, "<html>")
            #expect(try stated.parse(&unreadable) == Gone(text: nil, status: .internalServerError))
        }

        @Test
        func `a success is not read as a refusal`() {
            var success = response(.ok, "[]")
            #expect(throws: HTTP.Router.Error.mismatch) { try stated.parse(&success) }
        }

        @Test
        func `a refusal is written as its status and body`() throws {
            var written = HTTP.Router.Response(status: .ok)
            try stated.serialize(Gone(text: "moved", status: .gone), into: &written)
            #expect(written.status == .gone)
            #expect(written.content == Swift.Array(#"["moved"]"#.utf8).map(Byte.init(bitPattern:)))
            var bare = response(.ok, "old")
            try stated.serialize(Gone(text: nil, status: .notFound), into: &bare)
            #expect(bare.status == .notFound)
            #expect(bare.content == nil)
        }

        @Test
        func `a refusal without a body leaves no content type of an earlier one`() throws {
            var written = response(.ok, "old")
            written.headers.append(try HTTP.Field(name: "Content-Type", value: "text/plain"))
            try stated.serialize(Gone(text: nil, status: .notFound), into: &written)
            #expect(written.headers.isEmpty)
        }
    }
#endif
