import HTTP

#if !hasFeature(Embedded)
    import Lock
#endif

extension HTTP.Router {

    final class Shelf<Value>: Sendable {
        let make: @Sendable () -> Value

        #if !hasFeature(Embedded)
            // SAFETY: a lock, not an actor or an atomic: every caller is synchronous and takes a value out of an array.
            let kept = Lock<[Kept<Value, Value>]>([])
        #endif

        init(_ make: @escaping @Sendable () -> Value) {
            self.make = make
        }
    }
}

extension HTTP.Router.Shelf {

    func lending<Result: ~Copyable, Failure: Swift.Error>(
        to body: (borrowing Value) throws(Failure) -> Result
    ) throws(Failure) -> Result {
        #if hasFeature(Embedded)
            return try body(make())
        #else
            return try HTTP.Router.lending(
                taking: { kept.withLock { $0.popLast() } },
                returning: { one in kept.withLock { $0.append(one) } },
                making: make,
                to: body
            )
        #endif
    }
}
