#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import Testing

    private enum Fixture {
        static let form = HTTP.Body.Multipart.Form(Form.Dictionary(Form.Scalar<Swift.String>()))

        static let values = ["a": "1"]
    }

    extension Allocations {
        @Test
        func `multipart form bodies`() {
            Self.record("HTTP.Body.Multipart.Form.serialize(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                do {
                    try Fixture.form.serialize(Fixture.values, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Form.encode(_:into:)", expected: 2) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try Fixture.form.encode(Fixture.values, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
