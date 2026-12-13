#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Foundation_Integration
    import IETF_RFC_9110
    import Testing

    extension Allocations {
        @Test
        func `foundation JSON bodies`() {
            Self.record("HTTP.Body.Foundation.JSON.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Body.Foundation.JSON<Int>())
            }
            Self.record("HTTP.Body.Foundation.JSON.contentType", expected: 0) {
                Benchmark.consume(HTTP.Body.Foundation.JSON<Int>.contentType)
            }
            Self.record("HTTP.Body.Foundation.JSON.parse(_:)", expected: 10) {
                var input: [Byte] = [Byte(bitPattern: 0x37)]
                do {
                    Benchmark.consume(try HTTP.Body.Foundation.JSON<Int>().parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Foundation.JSON.serialize(_:into:)", expected: 9) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try HTTP.Body.Foundation.JSON<Int>().serialize(7, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
