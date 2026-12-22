#if Form
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Query.Form Tests` {

        @Form
        struct Window: Hashable, Sendable {
            var limit: Int
        }

        @Test
        func `a named record is a query under its name and reads back`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list"))
            let query = HTTP.Query.form("page", Window.self)

            try query.serialize(Window(limit: 2), into: &request)

            #expect(request.target.reference == "/list?page%5Blimit%5D=2")
            #expect(try query.parse(&request) == Window(limit: 2))
        }
    }
#endif
