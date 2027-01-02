#if Interface && JSON
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Test_Support
    import IETF_RFC_9110
    import JSON
    import JSON_Macros
    import Testing

    @Coded(nulls: .omitted)
    private struct Detail: HTTP.Explanation, JSON.Coded {
        var error: String?
        var message: String?

        init(error: String? = nil, message: String? = nil) {
            self.error = error
            self.message = message
        }

        init(code: String?, reason: String?) {
            self.init(error: code, message: reason)
        }

        var code: String? { error }

        var reason: String? { message }
    }

    @Suite
    struct `HTTP.Explained Tests` {

        @Test
        func `an explanation keeps the code and reason it is made of`() {
            #expect(HTTP.Router.Laws.explains(Detail.self, code: "c", reason: "r"))
        }

        @Test
        func `a refusal is written as it is read`() throws {
            let refusal = HTTP.Explained<Detail>.refused(.conflict, code: "taken", reason: "the name is taken", content: [])
            var response = HTTP.Router.Response.blank
            try HTTP.Explained<Detail>.refusal.serialize(refusal, into: &response)
            let content = try #require(response.content)

            #expect(response.status == .conflict)
            #expect(
                try HTTP.Explained<Detail>.refusal.parse(&response)
                    == .refused(.conflict, code: "taken", reason: "the name is taken", content: content)
            )
            #expect(response.content == nil)
        }

        @Test(arguments: [nil, "<html>"] as [String?])
        func `an error without an explanation keeps its status and its body`(text: String?) throws {
            var response = HTTP.Router.Response(status: .badRequest)
            response.content = text.map { [Byte](bitPatterns: $0.utf8) }
            let content = response.content ?? []

            #expect(try HTTP.Explained<Detail>.refusal.parse(&response) == .refused(.badRequest, code: nil, reason: nil, content: content))
        }

        @Test
        func `a call that is not sent or not read is unreachable or unreadable`() {
            #expect(HTTP.Explained<Detail>.unreachable(HTTP.Router.Error.mismatch) == .unreachable)
            #expect(HTTP.Explained<Detail>.unreadable(.mismatch) == .unreadable)
        }

        @Test
        func `a success is not a refusal, and only a refusal is written`() {
            var response = HTTP.Router.Response(status: .ok)
            #expect(throws: HTTP.Router.Error.mismatch) { try HTTP.Explained<Detail>.refusal.parse(&response) }
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Explained<Detail>.refusal.serialize(.unreadable, into: &response)
            }
        }
    }
#endif
