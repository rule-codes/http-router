#if XML
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_XML
    import IETF_RFC_9110
    import Testing
    import XML

    @Suite
    struct `HTTP.Body.XML Tests` {

        private var body: HTTP.Body.Coded<HTTP.Body.XML<[String]>> {
            .init(HTTP.Body.XML(.list("Tag", String.markup), as: XML.Tag("Tagging", namespace: "http://example.com/")))
        }

        @Test
        func `A body is a document with its media type`() throws {
            var request = HTTP.Router.Request.blank
            try body.serialize(["a", "b"], into: &request)
            #expect(request.headers[.contentType].map(\.text) == ["application/xml"])
            #expect(
                String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
                    == "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Tagging xmlns=\"http://example.com/\"><Tag>a</Tag><Tag>b</Tag></Tagging>"
            )
            #expect(try body.parse(&request) == ["a", "b"])
        }

        @Test
        func `An optional body that is nil sends no content`() throws {
            let optional = HTTP.Body.Optional(body)
            var request = HTTP.Router.Request.blank
            try optional.serialize(nil, into: &request)
            #expect(request.content == nil)
            #expect(try optional.parse(&request) == nil)
            try optional.serialize([], into: &request)
            #expect(try optional.parse(&request) == [])
        }
    }
#endif
