#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import Testing

    extension Allocations {
        @Test
        func `segments from a path`() {
            Self.record("HTTP.Segments.init(_: Swift.String)", expected: 1) {
                Benchmark.consume(HTTP.Segments("/api/v1/users"))
            }
        }
    }
#endif
