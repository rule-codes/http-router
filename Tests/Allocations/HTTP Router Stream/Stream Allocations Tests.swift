#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Stream
    import Testing

    private enum Fixture {
        static let elements = [1]

        static let stream = HTTP.Stream<Int, CancellationError>(Fixture.elements)
    }

    extension Allocations {
        @Test
        func `a stream of given elements keeps them in closures`() {
            Self.record("HTTP.Stream.init(_: [Element])", expected: 1) {
                Benchmark.consume(HTTP.Stream<Int, CancellationError>(Fixture.elements))
            }
            Self.record("HTTP.Stream.makeAsyncIterator()", expected: 2) {
                Benchmark.consume(Fixture.stream.makeAsyncIterator())
            }
        }
    }
#endif
