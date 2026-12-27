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

        @Form
        struct Selection: Hashable, Sendable {
            var ids: [Int]?
        }

        @Test
        func `a list below its minimum is refused with its place before the request is written`() throws {
            var request = HTTP.Router.Request(method: .delete, target: try HTTP.Target("/list"))
            let query = HTTP.Query.form(Selection.self).atLeast(1, "ids") { $0.ids?.count }

            #expect(
                throws: HTTP.Router.Error.refused(.init(.query("ids"), expected: "a list of at least 1", reason: "too few"))
            ) {
                try query.serialize(Selection(ids: []), into: &request)
            }
            #expect(request.target.reference == "/list")

            try query.serialize(Selection(ids: nil), into: &request)
            #expect(request.target.reference == "/list")

            try query.serialize(Selection(ids: [3]), into: &request)
            #expect(request.target.reference != "/list")
        }

        @Test
        func `a list in a named query is refused under that name`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list"))
            let query = HTTP.Query.form("filter", Selection.self).atLeast(2, "ids") { $0.ids?.count }

            #expect(
                throws: HTTP.Router.Error.refused(.init(.query("filter[ids]"), expected: "a list of at least 2", reason: "too few"))
            ) {
                try query.serialize(Selection(ids: [1]), into: &request)
            }
        }

        @Test
        func `a named record is a query under its name and reads back`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list"))
            let query = HTTP.Query.form("page", Window.self)

            try query.serialize(Window(limit: 2), into: &request)

            #expect(request.target.reference == "/list?page%5Blimit%5D=2")
            #expect(try query.parse(&request) == Window(limit: 2))
        }

        @Test
        func `an invalid field of a named query is refused by its path`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list?page%5Blimit%5D=x"))

            let thrown = #expect(throws: HTTP.Router.Error.self) { try HTTP.Query.form("page", Window.self).parse(&request) }
            guard case .refused(let refusal) = try #require(thrown) else {
                Issue.record("not refused")
                return
            }
            #expect(refusal.place == .query("page[limit]"))
        }

        @Test(arguments: [
            ("/list", "limit", "Window", "missing"),
            ("/list?limit=x", "limit", "Int", "invalid value"),
            ("/list?limit=1&limit=2", "limit", "Window", "repeated"),
            ("/list?limit%5Bleast%5D=1", "limit", "a value", "wrong shape"),
        ])
        func `a refused query says which name, what was expected there and why`(
            address: String,
            name: String,
            expected: String,
            reason: String
        ) throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target(address))
            #expect(throws: HTTP.Router.Error.refused(.init(.query(name), expected: expected, reason: reason))) {
                try HTTP.Query.form(Window.self).parse(&request)
            }
        }

        @Test
        func `a query that is one value without a name is refused without a name`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list"))
            #expect(throws: HTTP.Router.Error.refused(.init(.query(""), expected: "Int", reason: "missing"))) {
                try HTTP.Query.form(Int.self).parse(&request)
            }
        }

        @Test
        func `a value the form refuses is not written`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/list"))
            #expect(throws: HTTP.Router.Error.unprintable) {
                try HTTP.Query.form([String: String].self).serialize(["": "a"], into: &request)
            }
            #expect(request.target.reference == "/list")
        }
    }
#endif
