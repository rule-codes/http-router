#if Interface
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Interface
    import Testing

    enum Loose {
        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Bell: Bell.Interface, Sendable {
            protocol Interface {
                func ring(pairs: [HTTP.Query.Pair]) -> String
            }
        }
    }

    extension Loose.Bell.Ring: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            HTTP.Query.Pairs()
            HTTP.Method.get
        }
    }

    @Suite
    struct `HTTP.Routed Tests` {

        @Test
        func `an operation outside an HTTP interface is a POST to its name`() {
            #expect(Loose.Bell.Ring.method == .post)
            #expect(Loose.Bell.Ring.segments.values == ["ring"])
            #expect(Loose.Bell.Ring.address == "/ring")
        }

        @Test
        func `a route that begins with a value prints it and reads it back`() throws {
            let input = Loose.Bell.Ring.Input(pairs: [HTTP.Query.Pair("note", "c")])
            let request = try Loose.Bell.Ring.route.request(for: input)

            #expect(request.method == .get)
            #expect(try Loose.Bell.Ring.route.call(for: request) == input)
        }

        #if JSON && Form
            @Test
            func `a generated route says which path part does not fit`() throws {
                let request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/v1/ledger/accounts/a/lines/x"))
                #expect(throws: HTTP.Router.Error.refused(.init(.path(6), expected: "Int"))) {
                    try Shop.Ledger.Line.route.call(for: request)
                }
            }
        #endif
    }
#endif
