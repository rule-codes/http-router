#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Stream
    import JSON
    import Testing

    extension Allocations {
        @Test
        func `a json part keeps its reading and its writing as two closures`() {
            Self.record("HTTP.Reply.Stream.Parts.json", expected: 2) {
                Benchmark.consume(HTTP.Reply.Stream.Parts<Double>.json)
            }
        }
    }
#endif
