#if Stream && Interface && JSON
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
    }

    extension HTTP.Stream: AsyncSequence {

        public func makeAsyncIterator() -> Iterator { start() }
    }
#endif
