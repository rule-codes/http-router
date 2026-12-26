#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Stream
    import JSON
    import Testing

    private enum Fixture {
        static let elements = [1]

        static let stream = HTTP.Stream<Int, CancellationError>(Fixture.elements)
    }

    extension Allocations {
        @Test
        func `a json part keeps its reading and its writing as two closures`() {
            Self.record("HTTP.Reply.Stream.Parts.json", expected: 2) {
                Benchmark.consume(HTTP.Reply.Stream.Parts<Double>.json)
            }
        }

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
