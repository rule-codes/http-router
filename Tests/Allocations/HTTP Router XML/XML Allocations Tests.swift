#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Reply
    import HTTP_Router_XML
    import IETF_RFC_9110
    import Testing
    import XML

    private enum Fixture {
        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let coder = XML.Coder<Int>(read: { _ in 1 }, write: { _, _ in })

        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let tag = XML.Tag("a")

        static let response = HTTP.Router.Response(status: .ok)

        // SAFETY: built once and never mutated; the serialized counted calls only read it.
        nonisolated(unsafe) static let body = HTTP.Body.XML(Fixture.coder, as: Fixture.tag)

        static let reply = HTTP.Reply.XML(Fixture.coder, as: Fixture.tag)
    }

    extension Allocations {
        @Test
        func `xml owns the tree it reads or writes and the text it copies out`() {
            Self.record("HTTP.Body.XML.parse(_:)", expected: 2) {
                var input = [Byte(bitPattern: 0x61)]
                do {
                    Benchmark.consume(try Fixture.body.parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.XML.serialize(_:into:)", expected: 5) {
                var buffer: [Byte] = []
                do {
                    try Fixture.body.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `an xml reply owns its member, its document and its header fields`() {
            Self.record("HTTP.Reply.XML.init(_:as:within:)", expected: 5) {
                Benchmark.consume(HTTP.Reply.XML(Fixture.coder, as: Fixture.tag, within: Fixture.tag))
            }
            Self.record("HTTP.Reply.XML.serialize(_:into:)", expected: 6) {
                var buffer = Fixture.response
                do {
                    try Fixture.reply.serialize(1, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
