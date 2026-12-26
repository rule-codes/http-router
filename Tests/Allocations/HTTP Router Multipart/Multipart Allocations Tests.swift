#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Form
    import IETF_RFC_7578
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import Testing

    private struct Note: LosslessStringConvertible, Form.Coded {
        let description: Swift.String

        init(_ description: Swift.String) {
            self.description = description
        }

        static var fields: Form.Scalar<Note> { .init() }
    }

    private enum Fixture {
        static let form = HTTP.Body.Multipart.Form(Form.Dictionary(Form.Scalar<Swift.String>()))

        static let values = ["a": "1"]

        static let parts: HTTP.Body.Multipart.Output = {
            do throws(any Swift.Error) {
                return .init(fields: [try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1")], files: [])
            } catch {
                fatalError("\(error)")
            }
        }()
    }

    extension Allocations {
        @Test
        func `a multipart body owns each part and boundary it builds`() {
            Self.record("HTTP.Body.multipart(_: Value.Type) where Value: Form::Form.Coded", expected: 0) {
                Benchmark.consume(HTTP.Body.multipart(Note.self))
            }
            Self.record("HTTP.Body.Multipart.serialize(_:into:)", expected: 10) {
                var buffer: [Byte] = []
                do {
                    try HTTP.Body.Multipart().serialize(Fixture.parts, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.encode(_:into:)", expected: 10) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try HTTP.Body.Multipart().encode(Fixture.parts, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Form.serialize(_:into:)", expected: 13) {
                var buffer: [Byte] = []
                do {
                    try Fixture.form.serialize(Fixture.values, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Form.encode(_:into:)", expected: 13) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try Fixture.form.encode(Fixture.values, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
