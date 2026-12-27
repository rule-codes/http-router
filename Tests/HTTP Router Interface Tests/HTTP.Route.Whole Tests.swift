#if Interface && JSON
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros
    import Testing

    enum Vault {

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable", "JSON::JSON.Coded"], inputAttributes: "@Coded")
        struct Keys: Keys.Interface, Sendable {

            protocol Interface {
                func add(name: String, turns: Int) async throws(Board.Refused) -> Board.Note
                func reset(name: String, turns: Int) async throws(Board.Refused) -> Board.Note
            }
        }
    }

    extension Vault.Keys: HTTP.Interface {}

    extension Vault.Keys.Add: HTTP.Operation {}

    extension Vault.Keys.Reset: HTTP.Operation {

        static var segments: HTTP.Segments { .init([]) }
    }

    @Suite
    struct `HTTP.Route.Whole Tests` {

        @Test
        func `an operation at the root is asked at the root, and reads back`() throws {
            let input = Vault.Keys.Reset.Input(name: "a", turns: 2)
            let request = try Vault.Keys.Reset.route.request(for: input)
            #expect(request.target.reference == "/")
            #expect(try Vault.Keys.Reset.route.call(for: request) == input)
        }

        @Test
        func `another method, another path or a longer path is another operation`() throws {
            let request = try Vault.Keys.Add.route.request(for: .init(name: "a", turns: 2))
            #expect(request.target.reference == "/add")

            var got = request
            got.method = .get
            #expect(throws: HTTP.Router.Error.mismatch) { try Vault.Keys.Add.route.parse(&got) }

            for address in ["/remove", "/add/more", "/"] {
                var other = request
                other.target = try HTTP.Target(address)
                #expect(throws: HTTP.Router.Error.mismatch) { try Vault.Keys.Add.route.parse(&other) }
            }
        }
    }
#endif
