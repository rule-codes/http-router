#if Interface && JSON && Form
    import Byte
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import Interface
    import Testing

    enum Desk {
        @Form
        struct Naming: Hashable, Sendable, Form.Coded {
            var name: String
            var reason: String?
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Settings: Settings.Interface, Sendable {
            protocol Interface {
                func rename(_ form: Desk.Naming) async throws(Board.Refused) -> Board.Note
            }
        }
    }

    extension Desk.Settings: HTTP.Interface {
        static var segments: HTTP.Segments { .init("account") }
    }

    extension Desk.Settings.Rename: HTTP.Operation {}

    @Suite
    struct `Form Defaults` {

        @Test
        func `an operation whose one input is a form is a POST to its path with the form as its body`() throws {
            let input = Desk.Settings.Rename.Input(Desk.Naming(name: "Ada", reason: nil))
            let request = try Desk.Settings.Rename.route.request(for: input)

            #expect(request.method == .post)
            #expect(request.target.reference == "/account/rename")
            #expect(Desk.Settings.Rename.address == "/account/rename")
            #expect(request.content.map { String(decoding: $0.map(UInt8.init(bitPattern:)), as: UTF8.self) } == "name=Ada")
            #expect(try Desk.Settings.Rename.route.call(for: request) == input)
        }
    }
#endif
