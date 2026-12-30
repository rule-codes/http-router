#if Interface
    public import HTTP

    extension HTTP {

        public struct Stream<Element: Sendable, Failure: Swift.Error>: Sendable {

            let start: @Sendable () -> Iterator

            public init(_ start: @escaping @Sendable () -> Iterator) {
                self.start = start
            }
        }
    }

    extension HTTP.Stream {

        public init(_ elements: [Element]) {
            self.init {
                var rest = elements[...]
                return Iterator { () async throws(Failure) -> Element? in rest.popFirst() }
            }
        }

        public init<Source: AsyncSequence & Sendable>(
            _ source: Source,
            transform: @escaping @Sendable (Source.Failure) -> Failure
        ) where Source.Element == Element {
            self.init {
                var iterator = source.makeAsyncIterator()
                return Iterator { () async throws(Failure) -> Element? in
                    do throws(Source.Failure) {
                        return try await iterator.next(isolation: #isolation)
                    } catch {
                        throw transform(error)
                    }
                }
            }
        }
    }

    extension HTTP.Stream: AsyncSequence {

        public func makeAsyncIterator() -> Iterator { start() }
    }
#endif
