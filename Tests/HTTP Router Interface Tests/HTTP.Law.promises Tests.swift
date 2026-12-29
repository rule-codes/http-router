#if Interface
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import Interface
    import Operation
    import Testing

    @Interface
    struct Ledger: Ledger.Interface, Sendable {
        protocol Interface {
            func look() async
            func keep() async
            func add() async
        }
    }

    extension Ledger.Look: Operation::Operation.Safe {}

    extension Ledger.Keep: Operation::Operation.Idempotent {}

    @Suite
    struct `HTTP.Law.promises Tests` {

        @Test(arguments: [
            (HTTP.Method.get, true), (.put, true), (.delete, true), (.post, true),
        ])
        func `a safe operation keeps what each method promises`(method: HTTP.Method, isKept: Bool) {
            #expect(HTTP.Law.promises(Ledger.Look.self, by: method) == isKept)
        }

        @Test(arguments: [
            (HTTP.Method.get, false), (.put, true), (.delete, true), (.post, true),
        ])
        func `an idempotent operation that is not safe does not keep the promise of a safe method`(method: HTTP.Method, isKept: Bool) {
            #expect(HTTP.Law.promises(Ledger.Keep.self, by: method) == isKept)
        }

        @Test(arguments: [
            (HTTP.Method.get, false), (.put, false), (.delete, false), (.post, true),
        ])
        func `an operation that states nothing keeps only the promise of a method that promises nothing`(method: HTTP.Method, isKept: Bool) {
            #expect(HTTP.Law.promises(Ledger.Add.self, by: method) == isKept)
        }
    }
#endif
