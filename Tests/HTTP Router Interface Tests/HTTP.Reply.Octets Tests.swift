#if Interface && JSON && Form
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IANA_Media_Types
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Reply.Octets Tests` {

        @Test
        func `the media type takes the place of the one before it`() throws {
            var response = HTTP.Router.Response(status: .notFound, headers: [HTTP.Field(name: .contentType, value: .init(unchecked: "text/html"))])

            try HTTP.Reply.Octets(.plain).serialize(bytes("a"), into: &response)

            #expect(response.status == .ok)
            #expect(response.headers[.contentType].map(\.text) == ["text/plain"])
            #expect(response.content == bytes("a"))
        }

        @Test
        func `a media type that would break its field is not written`() {
            var response = HTTP.Router.Response.blank

            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Reply.Octets(type: "text", subtype: "a\r\nb").serialize([], into: &response)
            }
            #expect(response == .blank)
        }

        @Test
        func `text that is no UTF-8 is malformed and stays in the response`() {
            var response = HTTP.Router.Response(status: .ok, content: [Byte(bitPattern: 0xFF)])

            #expect(throws: HTTP.Router.Error.malformed) { try HTTP.Reply.Text().parse(&response) }
            #expect(response.content == [Byte(bitPattern: 0xFF)])
        }
    }

    private struct Broken: Coding {
        typealias Input = HTTP.Router.Response
        typealias Output = Shop.Failure
        typealias Buffer = HTTP.Router.Response
        typealias Failure = HTTP.Router.Error
        typealias Body = Never

        func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Shop.Failure { throw .malformed }

        func serialize(_ output: Shop.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {}
    }

    @Suite
    struct `HTTP.Reply.Answer Tests` {

        @Test
        func `a refusal that is malformed is not read as a success`() {
            var response = HTTP.Router.Response(status: .noContent)

            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Reply.Answer(HTTP.Reply.Ignored(), or: Broken()).parse(&response)
            }
        }
    }
#endif
