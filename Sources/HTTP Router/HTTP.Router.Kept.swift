import HTTP

#if !hasFeature(Embedded)
    import Lock
#endif

extension HTTP.Router {

    // SAFETY: a value is removed from `shelf` for the whole time it is used, so no two threads reach one value.
    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: a value moves from one thread to the next through `shelf` and is held by one of them at a time.
    final class Kept<Key, Value>: @unchecked Sendable {
        let value: Value

        init(_ value: Value) {
            self.value = value
        }
    }
}

extension HTTP.Router {

    #if !hasFeature(Embedded)
        // SAFETY: a lock, not an actor or an atomic: every caller is synchronous and takes a value out of a dictionary.
        private static let shelf = Lock<[ObjectIdentifier: [any Sendable]]>([:])
    #endif

    package static func lending<Key, Value, Result: ~Copyable, Failure: Swift.Error>(
        _: Key.Type,
        _ make: () -> Value,
        to body: (borrowing Value) throws(Failure) -> Result
    ) throws(Failure) -> Result {
        #if hasFeature(Embedded)
            return try body(make())
        #else
            let key = ObjectIdentifier(Kept<Key, Value>.self)
            return try lending(
                taking: {
                    shelf.withLock { shelf in shelf.index(forKey: key).flatMap { shelf.values[$0].popLast() } } as? Kept<Key, Value>
                },
                returning: { (kept: Kept<Key, Value>) in
                    shelf.withLock { shelf in
                        guard let index = shelf.index(forKey: key) else {
                            shelf[key] = [kept]
                            return
                        }
                        shelf.values[index].append(kept)
                    }
                },
                making: make,
                to: body
            )
        #endif
    }

    #if !hasFeature(Embedded)
        static func lending<Key, Value, Result: ~Copyable, Failure: Swift.Error>(
            taking take: () -> Kept<Key, Value>?,
            returning give: (Kept<Key, Value>) -> Void,
            making make: () -> Value,
            to body: (borrowing Value) throws(Failure) -> Result
        ) throws(Failure) -> Result {
            let kept = take() ?? Kept(make())
            defer { give(kept) }
            return try body(kept.value)
        }
    #endif
}
