#if Either
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import Parser
    import Serializer
    import Testing

    @Suite
    struct `HTTP.Reply.Followed Tests` {

        private let followed = HTTP.Reply.Followed(HTTP.Content<HTTP.Router.Response, Swift.String.Coder.Lossless<Word>>(.init()))

        @Test
        func `a redirect that is not followed reads as nothing and its content is dropped`() throws {
            var response = HTTP.Router.Response(status: .movedPermanently)
            response.content = bytes("moved")
            #expect(try followed.parse(&response) == nil)
            #expect(response.content == nil)
        }

        @Test
        func `nothing is written as 302 without content`() throws {
            var response = HTTP.Router.Response(status: .ok)
            response.content = bytes("old")
            try followed.serialize(nil, into: &response)
            #expect(response.status == .found)
            #expect(response.content == nil)
        }

        @Test
        func `the reply a redirect led to is written and read as the reply itself`() throws {
            var response = HTTP.Router.Response(status: .ok)
            try followed.serialize(Word("ada"), into: &response)
            #expect(response.status == .ok)
            #expect(response.content == bytes("ada"))
            #expect(try followed.parse(&response) == Word("ada"))
        }
    }
#endif
