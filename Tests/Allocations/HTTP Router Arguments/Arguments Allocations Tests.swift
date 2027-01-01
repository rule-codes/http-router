#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Arguments
    import HTTP_Router_Multipart
    import HTTP_Router_Reply
    import JSON
    import Testing

    private struct Upload: HTTP.Body.Multipart.Upload {
        var values: [Swift.String: Swift.String]
        var files: [Swift.String: [HTTP.Body.Multipart.File]]

        init?(values: [Swift.String: Swift.String], files: [Swift.String: [HTTP.Body.Multipart.File]]) {
            self.values = values
            self.files = files
        }
    }

    private enum Fixture {
        static let named = HTTP.Reply.Named<Int>(
            reading: { _, _ in 1 },
            writing: { value throws(JSON.Error) in ("ok", try Int.coder.json(value)) }
        )
    }

    extension Allocations {
        @Test
        func `a reply under its case name is written as an object of its own`() {
            Self.record("HTTP.Reply.Named.init(reading:writing:)", expected: 0) {
                Benchmark.consume(HTTP.Reply.Named<Int>(reading: { _, _ in 1 }, writing: { _ throws(JSON.Error) in ("ok", JSON(true)) }))
            }
            Self.record("HTTP.Reply.Named.serialize(_:into:)", expected: 2) {
                var buffer: JSON.String.Buffer = []
                do {
                    try Fixture.named.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `the shape and the coder of a reply's parts are built as values`() {
            Self.record("HTTP.Reply.Message.coder", expected: 2) {
                Benchmark.consume(HTTP.Reply.Message<HTTP.Reply.Nothing, HTTP.Reply.Nothing>.coder)
            }
            Self.record("HTTP.Reply.Nothing.JSON.shape", expected: 1) {
                Benchmark.consume(HTTP.Reply.Nothing.JSON().shape)
            }
        }

        @Test
        func `the shape of an upload's arguments is built along the trail`() {
            Self.record("HTTP.Body.Multipart.Arguments.shape(in:)", expected: 3) {
                var trail = JSON.Shape.Trail()
                Benchmark.consume(HTTP.Body.Multipart.Arguments<Upload>().shape(in: &trail))
            }
        }
    }
#endif
