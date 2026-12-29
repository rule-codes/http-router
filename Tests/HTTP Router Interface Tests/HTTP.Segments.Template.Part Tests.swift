#if Interface && JSON && Form
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import Interface
    import JSON
    import Testing

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "Form::Form.Coded"], inputAttributes: "@Form")
    struct Shelves: Shelves.Interface, Sendable {
        protocol Interface {
            func zero(book: String?) async throws(Board.Refused) -> Board.Note
            func negative(book: String?) async throws(Board.Refused) -> Board.Note
        }
    }

    extension Shelves: HTTP.Interface {}

    extension Shelves.Zero: HTTP.Operation, HTTP.Queried {
        static var paths: [HTTP.Segments.Template] { [["zero", .field("book", segments: 0)]] }
    }

    extension Shelves.Negative: HTTP.Operation, HTTP.Queried {
        static var paths: [HTTP.Segments.Template] { [["negative", .field("book", segments: -1)]] }
    }

    @Suite
    struct `HTTP.Segments.Template.Part Tests` {

        @Test(arguments: ["/zero", "/negative", "/negative/a"])
        func `a field that takes no segment, or fewer, is at no address`(address: String) {
            #expect(throws: HTTP.Router.Error.mismatch) {
                var request = HTTP.Router.Request(method: .post, target: .init(unchecked: address))
                return try Shelves.router.parse(&request)
            }
        }
    }
#endif
