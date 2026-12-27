#if Interface && JSON && Form
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros
    import Testing

    enum Library {
        enum Shelf: String, Hashable, Sendable, Form.Coded, JSON.Coded {
            case upper
            case lower
        }

        @Interface(
            inputConformances: ["Swift.Hashable", "Swift.Sendable", "JSON::JSON.Coded", "Form::Form.Coded"],
            inputAttributes: "@Coded",
            "@Form"
        )
        struct Books: Books.Interface, Sendable {
            protocol Interface {
                func search(words: String?, shelf: Library.Shelf?, limit: Int?) async throws(Board.Refused) -> Board.Note
                func volume(book: String, edition: String?) async throws(Board.Refused) -> Board.Note
                func cover(book: String) async throws(Board.Refused) -> Board.Note
                func loans(run: Int?, book: String?) async throws(Board.Refused) -> Board.Note
                func recent(limit: Int?) async throws(Board.Refused) -> Board.Note
                func count() async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "Form::Form.Coded"], inputAttributes: "@Form")
        struct Plain: Plain.Interface, Sendable {
            protocol Interface {
                func page(term: String, page: Int?) async throws(Board.Refused) -> Board.Note
                func one(term: String) async throws(Board.Refused) -> Board.Note
                func all(limit: Int?) async throws(Board.Refused) -> Board.Note
                func tagged(labels: [String: String]) async throws(Board.Refused) -> Board.Note
                func sheet(number: Int?) async throws(Board.Refused) -> Board.Note
                func shelve(labels: [String: String]) async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(
            inputConformances: ["Swift.Hashable", "Swift.Sendable", "JSON::JSON.Coded", "Form::Form.Coded"],
            inputAttributes: "@Form"
        )
        struct Cards: Cards.Interface, Sendable {

            protocol Interface {
                func issue(_ page: Lookup.Asking) async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "Form::Form.Coded"], inputAttributes: "@Form")
        struct Wrong: Wrong.Interface, Sendable {

            protocol Interface {
                func lost(term: String) async throws(Board.Refused) -> Board.Note
                func renamed(term: String) async throws(Board.Refused) -> Board.Note
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "Form::Form.Coded"])
        struct Loose: Loose.Interface, Sendable {

            protocol Interface {
                func label(labels: [String: String]) async throws(Board.Refused) -> Board.Note
                func rest(labels: [String: String]) async throws(Board.Refused) -> Board.Note
            }
        }
    }

    extension Library.Books: HTTP.Interface {
        static var segments: HTTP.Segments { .init("books") }
    }

    extension HTTP.Routed where Owner == Library.Books {
        static var method: HTTP.Method { .get }

        static var segments: HTTP.Segments { .init(["books", name + ".json"]) }
    }

    extension Library.Books.Search: HTTP.Operation, HTTP.Queried {
        static var names: [String: String] { ["words": "q"] }

        static func admits(_ value: String, for field: String) -> Bool { field != "limit" || value != "0" }
    }

    extension Library.Books.Volume: HTTP.Operation, HTTP.Queried {
        static var paths: [HTTP.Segments.Template] { [["books", .field("book", segments: 2), "volume.json"]] }
    }

    extension Library.Books.Cover: HTTP.Operation, HTTP.Queried {
        static var paths: [HTTP.Segments.Template] { [["books", .field("book", segments: 2, ending: ".json")]] }
    }

    extension Library.Books.Loans: HTTP.Operation, HTTP.Queried {
        static var paths: [HTTP.Segments.Template] { [["loans", .field("book", ending: ".json")], ["loans.json"]] }
    }

    extension Library.Books.Recent: HTTP.Operation, HTTP.Queried {}

    extension Library.Books.Count: HTTP.Operation {}

    extension Library.Plain: HTTP.Interface {}

    extension Library.Plain.Page: HTTP.Operation, HTTP.Queried {}

    extension Library.Plain.One: HTTP.Operation, HTTP.Queried {}

    extension Library.Plain.All: HTTP.Operation, HTTP.Queried {

        static var segments: HTTP.Segments { .init([]) }
    }

    extension Library.Plain.Tagged: HTTP.Operation, HTTP.Queried {}

    extension Library.Plain.Sheet: HTTP.Operation, HTTP.Queried {

        static var paths: [HTTP.Segments.Template] { [["sheets", .field("number")]] }
    }
    extension Library.Plain.Shelve: HTTP.Operation, HTTP.Queried {

        static var paths: [HTTP.Segments.Template] { [["shelves", .field("labels")], ["shelves"]] }
    }

    extension Library.Wrong: HTTP.Interface {}

    extension Library.Wrong.Lost: HTTP.Operation, HTTP.Queried {

        static var paths: [HTTP.Segments.Template] { [["lost", .field("terms")]] }
    }

    extension Library.Wrong.Renamed: HTTP.Operation, HTTP.Queried {

        static var names: [String: String] { ["terms": "q"] }
    }
    extension Library.Cards: HTTP.Interface {}

    extension Library.Cards.Issue: HTTP.Operation, HTTP.Queried {}

    extension Library.Cards.Issue.Input {

        static var coder: some JSON.Coding<Self> {
            JSON.String().map(to: { Self(Lookup.Asking(term: $0, page: nil)) }, from: { $0.page.term })
        }
    }
    extension Library.Loose: HTTP.Interface {}

    extension Library.Loose.Label: HTTP.Operation, HTTP.Queried {}

    extension Library.Loose.Rest: HTTP.Operation, HTTP.Queried {}

    extension Library.Loose.Label.Input {

        static var fields: some Form.Coding<Self> {
            Form.Dictionary(String.fields).map(to: { Self(labels: $0) }, from: { $0.labels })
        }
    }

    extension Library.Loose.Rest.Input {

        static var fields: some Form.Coding<Self> {
            Form.Record(Form.Member(prefixed: "label-", Form.Dictionary(String.fields))).map(
                to: { (labels: [String: String]) throws(Form.Error) -> Self in
                    guard !labels.isEmpty else { throw .shape(path: [], expected: "a label") }
                    return Self(labels: labels)
                },
                from: { $0.labels }
            )
        }
    }
    @Suite
    struct `HTTP.Route.Placed Tests` {

        static let addresses: [(call: Library.Books.Call, address: String)] = [
            (.search(.init(words: "a b&c", shelf: .lower, limit: 3)), "/books/search.json?q=a%20b%26c&shelf=lower&limit=3"),
            (.search(.init(words: nil, shelf: nil, limit: nil)), "/books/search.json"),
            (.volume(.init(book: "ada/notes", edition: "2")), "/books/ada/notes/volume.json?edition=2"),
            (.cover(.init(book: "ada/notes")), "/books/ada/notes.json"),
            (.loans(.init(run: 4, book: "ada")), "/loans/ada.json?run=4"),
            (.loans(.init(run: 4, book: nil)), "/loans.json?run=4"),
            (.recent(.init(limit: 2)), "/books/recent.json?limit=2"),
            (.count(.init()), "/books/count.json"),
        ]

        static func address(_ call: Library.Books.Call) throws -> String? {
            try Library.Books.router.request(for: call).target.reference
        }

        static func call(_ address: String, method: HTTP.Method = .get) throws -> Library.Books.Call {
            var request = HTTP.Router.Request(method: method, target: .init(unchecked: address))
            return try Library.Books.router.parse(&request)
        }

        @Test(arguments: addresses)
        func `an operation with a form as its input has each field in its path or its query, and reads back`(call: Library.Books.Call, address: String) throws {
            #expect(try Self.address(call) == address)
            #expect(try Self.call(address) == call)
            #expect(try Library.Books.router.request(for: call).content == nil)
        }

        @Test
        func `an input that is a form and no JSON is queried the same`() throws {
            #expect(try Library.Plain.router.request(for: .page(.init(term: "a", page: 2))).target.reference == "/page?term=a&page=2")
            #expect(try Library.Plain.router.request(for: .one(.init(term: "a"))).target.reference == "/one?term=a")
        }

        @Test
        func `a field left empty is absent, and a field the input does not have is ignored and left`() throws {
            #expect(try Self.call("/books/search.json?q=&shelf=&utm=x") == .search(.init(words: nil, shelf: nil, limit: nil)))
            #expect(try Self.call("/loans.json?book=ada") == .loans(.init(run: nil, book: nil)))
            var request = HTTP.Router.Request(method: .get, target: .init(unchecked: "/books/search.json?q=a&utm=x&words=b"))
            #expect(try Library.Books.router.parse(&request) == .search(.init(words: "a", shelf: nil, limit: nil)))
            #expect(request.target.query?.rawValue == "utm=x&words=b")
        }

        @Test
        func `a wrong value refuses the query by its name there, and a missing one too`() {
            #expect(throws: HTTP.Router.Error.refused(.init(.query("shelf"), expected: "Shelf", reason: "invalid value"))) {
                try Self.call("/books/search.json?shelf=middle")
            }
            #expect(throws: HTTP.Router.Error.refused(.init(.query("term"), expected: "Input", reason: "missing"))) {
                var request = HTTP.Router.Request(method: .post, target: .init(unchecked: "/page?page=2"))
                return try Library.Plain.router.parse(&request)
            }
        }

        @Test
        func `a value the operation does not admit refuses the query by its name there`() {
            #expect(throws: HTTP.Router.Error.refused(.init(.query("limit"), expected: "Input", reason: "not admitted"))) {
                try Self.call("/books/search.json?limit=0")
            }
        }

        @Test(arguments: ["/books/ada.json", "/books/ada/b/c.json", "/books/ada/b%2Fc.json", "/books//b.json", "/books/ada/b/other.json", "/loans/a/b.json"])
        func `a path with other parts than the field takes is another address`(address: String) {
            #expect(throws: HTTP.Router.Error.mismatch) { try Self.call(address) }
        }

        @Test
        func `a field that does not fill its parts of the path is not printed`() {
            for book in ["ada", "ada/b/c", "/b", ""] {
                #expect(throws: HTTP.Router.Error.unprintable) { try Self.address(.cover(.init(book: book))) }
            }
        }

        @Test(arguments: [(nil, "/"), (2, "/?limit=2")] as [(Int?, String)])
        func `an operation at the root is asked at the root, with a query or without`(limit: Int?, address: String) throws {
            let request = try Library.Plain.router.request(for: .all(.init(limit: limit)))
            #expect(request.target.reference == address)
            #expect(try Library.Plain.All.route.call(for: request) == .init(limit: limit))
        }

        @Test
        func `an input the form refuses, or that fills none of the paths, is not printed`() {
            #expect(throws: HTTP.Router.Error.unprintable) { try Library.Plain.router.request(for: .tagged(.init(labels: ["": "a"]))) }
            #expect(throws: HTTP.Router.Error.unprintable) { try Library.Plain.router.request(for: .sheet(.init(number: nil))) }
        }

        @Test
        func `a wrong value in the path is refused with what was expected there`() throws {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/sheets/x"))
            let thrown = #expect(throws: HTTP.Router.Error.self) { try Library.Plain.Sheet.route.parse(&request) }
            guard case .refused(let refusal) = try #require(thrown) else {
                Issue.record("not refused")
                return
            }
            #expect(refusal.expected == "Int")
            #expect(refusal.reason == "invalid value")
        }

        @Test
        func `an input whose one field is a form is queried by the name of that field`() throws {
            let input = Library.Cards.Issue.Input(Lookup.Asking(term: "ada", page: nil))
            let request = try Library.Cards.Issue.route.request(for: input)
            #expect(request.target.reference == "/issue?page%5Bterm%5D=ada")
            #expect(try Library.Cards.Issue.route.call(for: request) == input)
        }

        @Test
        func `a field of several values does not stand in a path of one text`() {
            #expect(throws: HTTP.Router.Error.unprintable) { try Library.Plain.Shelve.route.request(for: .init(labels: ["a": "b"])) }
        }

        @Test
        func `an input that names no field is not printed without what it holds, and reads as an empty one`() throws {
            #expect(throws: HTTP.Router.Error.unprintable) { try Library.Loose.Label.route.request(for: .init(labels: ["a": "b"])) }
            #expect(throws: HTTP.Router.Error.unprintable) { try Library.Loose.Rest.route.request(for: .init(labels: ["a": "b"])) }
            let request = try Library.Loose.Label.route.request(for: .init(labels: [:]))
            #expect(request.target.reference == "/label")
            #expect(try Library.Loose.Label.route.call(for: request) == .init(labels: [:]))
        }

        @Test
        func `an input refused as a whole is refused without a name`() {
            var request = HTTP.Router.Request(method: .post, target: .init(unchecked: "/rest"))
            #expect(throws: HTTP.Router.Error.refused(.init(.query(""), expected: "a label", reason: "wrong shape"))) {
                try Library.Loose.Rest.route.parse(&request)
            }
        }

        @Test
        func `an operation is asked with its method, and another method or a longer path is another operation`() throws {
            let request = try Library.Books.Search.route.request(for: .init(words: "a", shelf: nil, limit: nil))
            #expect(request.method == .get)

            var posted = request
            posted.method = .post
            #expect(throws: HTTP.Router.Error.mismatch) { try Library.Books.Search.route.parse(&posted) }

            var longer = HTTP.Router.Request(method: .get, target: try HTTP.Target("/books/search.json/more"))
            #expect(throws: HTTP.Router.Error.mismatch) { try Library.Books.Search.route.parse(&longer) }
        }

        @Test
        func `a path or a query that names a field the input does not have stops the process`() async {
            await #expect(processExitsWith: .failure) { _ = Library.Wrong.Lost.route }
            await #expect(processExitsWith: .failure) { _ = Library.Wrong.Renamed.route }
        }
    }
#endif
