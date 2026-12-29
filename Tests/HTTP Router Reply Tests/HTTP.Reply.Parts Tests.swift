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
    struct `HTTP.Reply.Parts Tests` {

        private typealias Text = HTTP.Content<HTTP.Router.Response, Swift.String.Coder.Lossless<Word>>

        private let location = HTTP.Header.Field<HTTP.Router.Response, Word>(.location)

        @Test
        func `a success is written with its status, header and body and read back`() throws {
            let parts = HTTP.Reply.Parts(location, Text(.init()))
            let message = HTTP.Reply.Message(status: .created, headers: Word("/2"), body: Word("ada"))

            var response = HTTP.Router.Response.blank
            try parts.serialize(message, into: &response)
            #expect(response.status == .created)
            #expect(response.headers[.location].map(\.text) == ["/2"])
            #expect(response.content == bytes("ada"))
            #expect(try parts.parse(&response) == message)
        }

        @Test(arguments: [HTTP.Status.found, .notFound])
        func `a status that is no success is malformed when read and unprintable when written`(status: HTTP.Status) {
            let parts = HTTP.Reply.Parts(HTTP.Reply.Nothing(), HTTP.Reply.Nothing())

            var read = HTTP.Router.Response(status: status)
            #expect(throws: HTTP.Router.Error.malformed) { try parts.parse(&read) }

            var written = HTTP.Router.Response.blank
            #expect(throws: HTTP.Router.Error.unprintable) {
                try parts.serialize(.init(status: status, headers: .init(), body: .init()), into: &written)
            }
            #expect(written == .blank)
        }

        @Test
        func `the message's status holds over the one its body writes`() throws {
            let parts = HTTP.Reply.Parts(HTTP.Reply.Nothing(), HTTP.Reply.Followed(Text(.init())), redirects: true)
            let message = HTTP.Reply.Message(status: .movedPermanently, headers: HTTP.Reply.Nothing(), body: Word?.none)

            var response = HTTP.Router.Response.blank
            try parts.serialize(message, into: &response)
            #expect(response.status == .movedPermanently)
            #expect(try parts.parse(&response) == message)
        }

        @Test
        func `a body told by its status is read and written under the message's status`() throws {
            let cases = HTTP.Reply.Cases<Bool>(
                reading: { (status: HTTP.Status, _: inout HTTP.Router.Response) throws(HTTP.Router.Error) in status == .accepted },
                writing: { (value: Bool, status: HTTP.Status, _: inout HTTP.Router.Response) throws(HTTP.Router.Error) in
                    guard value == (status == .accepted) else { throw .unprintable }
                }
            )
            let parts = HTTP.Reply.Parts(HTTP.Reply.Nothing(), cases)

            var response = HTTP.Router.Response.blank
            try parts.serialize(.init(status: .accepted, body: true), into: &response)
            #expect(response.status == .accepted)
            #expect(try parts.parse(&response).body)

            #expect(throws: HTTP.Router.Error.unprintable) {
                try parts.serialize(.init(status: .ok, body: true), into: &response)
            }
        }
    }
#endif
