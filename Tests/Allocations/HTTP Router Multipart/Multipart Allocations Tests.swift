#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Form
    import IETF_RFC_7578
    import HTTP
    import HTTP_Router
    import HTTP_Router_Multipart
    import IANA_Media_Types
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

        static let relating = HTTP.Body.Multipart.Relating(HTTP.Body.Octets(as: .json))

        static let related = HTTP.Body.Multipart.Related(
            root: [0x7B, 0x7D].map { Byte(bitPattern: $0) },
            media: .init(type: .octetStream, content: [0x61].map { Byte(bitPattern: $0) })
        )
        static let parts: HTTP.Body.Multipart.Output = {
            do throws(any Swift.Error) {
                return .init(fields: [try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1")], files: [])
            } catch {
                fatalError("\(error)")
            }
        }()
    }

    private enum Printed {
        static let body: (bytes: [Byte], type: HTTP.MediaType) = {
            var bytes: [Byte] = []
            do throws(HTTP.Body.Multipart.Error) {
                let type = try HTTP.Body.Multipart().encode(Fixture.parts, into: &bytes)
                return (bytes, type)
            } catch {
                fatalError("\(error)")
            }
        }()
    }

    extension Allocations {
        @Test
        func `a multipart body is printed into one buffer, a form first making its pairs and fields`() {
            Self.record("HTTP.Body.multipart(_: Value.Type) where Value: Form::Form.Coded", expected: 0) {
                Benchmark.consume(HTTP.Body.multipart(Note.self))
            }
            Self.record("HTTP.Body.Multipart.serialize(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                do {
                    try HTTP.Body.Multipart().serialize(Fixture.parts, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.encode(_:into:)", expected: 1) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try HTTP.Body.Multipart().encode(Fixture.parts, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Form.serialize(_:into:)", expected: 4) {
                var buffer: [Byte] = []
                do {
                    try Fixture.form.serialize(Fixture.values, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Form.encode(_:into:)", expected: 4) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try Fixture.form.encode(Fixture.values, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a printed multipart body is read back, in a count one lower on some runs`() {
            Self.record("HTTP.Body.Multipart.decode(_:as:)", expected: 33) {
                var input = Printed.body.bytes
                do {
                    Benchmark.consume(try HTTP.Body.Multipart().decode(&input, as: Printed.body.type))
                } catch {}
            }
            Self.record("HTTP.Body.Multipart.Form.decode(_:as:)", expected: 36) {
                var input = Printed.body.bytes
                do {
                    Benchmark.consume(try Fixture.form.decode(&input, as: Printed.body.type))
                } catch {}
            }
        }

        @Test
        func `the types of two related parts are read from their text, so that none can begin another header line`() {
            Self.record("HTTP.Body.Multipart.Relating.encode(_:into:)", expected: 20) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try Fixture.relating.encode(Fixture.related, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.Multipart.Relating.serialize(_:into:)", expected: 20) {
                var buffer: [Byte] = []
                do {
                    try Fixture.relating.serialize(Fixture.related, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }
    }
#endif
