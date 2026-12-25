#if Stream && Interface && JSON
    public import HTTP

    extension HTTP.Stream {

        // UNFROZEN: how it reads its next part changes with the implementation
        public struct Iterator {

            let advance: () async throws(Failure) -> Element?

            var isEnded = false

            public init(next: @escaping () async throws(Failure) -> Element?) {
                self.advance = next
            }
        }
    }

    extension HTTP.Stream.Iterator: AsyncIteratorProtocol {

        public mutating func next() async throws(Failure) -> Element? {
            guard !isEnded else { return nil }
            do throws(Failure) {
                guard let element = try await advance() else {
                    isEnded = true
                    return nil
                }
                return element
            } catch {
                isEnded = true
                throw error
            }
        }
    }
#endif
