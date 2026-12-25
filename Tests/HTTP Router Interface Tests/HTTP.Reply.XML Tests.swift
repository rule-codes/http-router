#if XML && Interface
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_XML
    import IETF_RFC_9110
    import Testing
    import XML

    @Suite
    struct `HTTP.Reply.XML Tests` {

        private func reply(_ text: String) -> HTTP.Router.Response {
            var response = HTTP.Router.Response.blank
            response.content = text.utf8.map(Byte.init(bitPattern:))
            return response
        }

        private static let tags = XML.Coder.list("Tag", String.markup)

        @Test
        func `A reply is the value of its root element`() throws {
            let coder = HTTP.Reply.XML(Self.tags, as: "TagSet")
            var response = reply("<?xml version=\"1.0\"?><TagSet xmlns=\"http://example.com/\"><Tag>a</Tag><Tag>b</Tag></TagSet>")
            #expect(try coder.parse(&response) == ["a", "b"])
        }

        @Test
        func `Another root element is refused`() {
            var response = reply("<Error><Code>InternalError</Code></Error>")
            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Reply.XML(Self.tags, as: "TagSet").parse(&response) }
        }

        @Test
        func `A reply within another element is found there and written there`() throws {
            let coder = HTTP.Reply.XML(Self.tags, as: "ListResult", within: "ListResponse")
            var response = HTTP.Router.Response.blank
            try coder.serialize(["a"], into: &response)
            let text = String(decoding: (response.content ?? []).map(\.bitPattern), as: UTF8.self)
            #expect(text == "<?xml version=\"1.0\" encoding=\"UTF-8\"?><ListResponse><ListResult><Tag>a</Tag></ListResult></ListResponse>")
            #expect(try coder.parse(&response) == ["a"])
        }
    }
#endif
