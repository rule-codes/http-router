#if Interface && JSON && Form
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Test_Support
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import Testing

    enum Lookup {
        @Form
        struct Asking: Hashable, Sendable, Form.Coded {
            var term: String
            var page: String?
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Catalogue: Catalogue.Interface, Sendable {
            protocol Interface {
                func search(_ form: Lookup.Asking) async throws(Board.Refused) -> Board.Note
                func leave(_ form: Lookup.Asking) async throws(Board.Refused) -> Board.Note
                func find(_ form: [String: String]) async throws(Board.Refused) -> Board.Note
            }
        }
    }

    extension Lookup.Catalogue: HTTP.Interface {
        static var segments: HTTP.Segments { .init("catalogue") }
    }

    extension Lookup.Catalogue.Search: HTTP.Operation, HTTP.Queried {
        static var method: HTTP.Method { .get }
    }

    extension Lookup.Catalogue.Leave: HTTP.Operation, HTTP.Queried {
        static var allowed: IETF.RFC.`3986`.ByteSet { .unreserved }
    }

    extension Lookup.Catalogue.Find: HTTP.Operation, HTTP.Queried {

        static var segments: HTTP.Segments { .init([]) }
    }
    @Suite
    struct `HTTP.Queried Tests` {

        @Test
        func `the address of a queried operation is one its route reads`() throws {
            #expect(try HTTP.Router.Laws.addresses(Lookup.Catalogue.Search.self, Lookup.Asking(term: "ada", page: nil)))
        }

        static func route<Route: HTTP.Routed>(of _: Route.Type) -> HTTP.Route<Route.Input> {
            Route.route
        }

        @Test
        func `an operation that is queried carries its one input in the query and no body`() throws {
            let input = Lookup.Catalogue.Search.Input(Lookup.Asking(term: "ada", page: nil))
            let request = try Self.route(of: Lookup.Catalogue.Search.self).request(for: input)

            #expect(request.method == .get)
            #expect(request.target.reference == "/catalogue/search?term=ada")
            #expect(request.content == nil)
            #expect(try Lookup.Catalogue.Search.route.call(for: request) == input)
        }

        @Test
        func `its address holds the input, escaped as the operation allows`() throws {
            let asking = Lookup.Asking(term: "a/b c", page: nil)

            #expect(Lookup.Catalogue.Leave.address == "/catalogue/leave")
            #expect(Lookup.Catalogue.Leave.address(asking) == "/catalogue/leave?term=a%2Fb%20c")
            #expect(Lookup.Catalogue.Search.address(asking) == "/catalogue/search?term=a/b%20c")
        }

        @Test
        func `a request is addressed to it only with its method and path`() throws {
            let leaving = try Lookup.Catalogue.Leave.route.request(for: .init(Lookup.Asking(term: "ada", page: nil)))
            let searching = try Lookup.Catalogue.Search.route.request(for: .init(Lookup.Asking(term: "ada", page: nil)))

            #expect(Lookup.Catalogue.Leave.addressed(leaving))
            #expect(!Lookup.Catalogue.Leave.addressed(searching))
        }

        @Test
        func `its address is its path alone where the input adds nothing to it or cannot be written`() {
            #expect(Lookup.Catalogue.Find.address(["a": "b"]) == "/?a=b")
            #expect(Lookup.Catalogue.Find.address([:]) == "/")
            #expect(Lookup.Catalogue.Find.address(["": "b"]) == "/")
        }
    }
#endif
