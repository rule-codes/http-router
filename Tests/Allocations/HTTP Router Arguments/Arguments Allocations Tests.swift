#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Router
    import HTTP_Router_Arguments
    import HTTP_Router_Reply
    import JSON
    import Testing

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
                var buffer: [UInt8] = []
                do {
                    try Fixture.named.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `an unshaped coder passes its value to the coder it wraps`() {
            Self.record("JSON.Unshaped.init(_:)", expected: 0) {
                Benchmark.consume(JSON.Unshaped(Int.coder))
            }
            Self.record("JSON.Unshaped.serialize(_:into:)", expected: 1) {
                var buffer: [UInt8] = []
                do {
                    try JSON.Unshaped(Int.coder).serialize(1, into: &buffer)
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
    }
#endif
