#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Testing

    private struct Word: LosslessStringConvertible, Form.Coded {
        let description: Swift.String

        init(_ description: Swift.String) {
            self.description = description
        }

        static var fields: Form.Scalar<Word> { .init() }
    }

    private enum Fixture {
        static let coder = Form.Dictionary(Form.Scalar<Swift.String>())

        static let values = ["a": "1"]

        static let marked: HTTP.Router.Request = {
            var request = HTTP.Router.Request.blank
            request.method = .post
            request.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/x-www-form-urlencoded")))
            request.content = "kind=x&a=1".utf8.map { Byte(bitPattern: $0) }
            return request
        }()

        static let segment: HTTP.Router.Request = {
            var request = HTTP.Router.Request.blank
            do throws(HTTP.Target.Error) {
                request.target = try HTTP.Target("/a")
            } catch {
                fatalError("\(error)")
            }
            return request
        }()

        static let request: HTTP.Router.Request = {
            var request = HTTP.Router.Request.blank
            do throws(HTTP.Target.Error) {
                request.target = try HTTP.Target("/f?a=1")
            } catch {
                fatalError("\(error)")
            }
            return request
        }()
    }

    extension Allocations {
        @Test
        func `form bodies`() {
            Self.record("HTTP.Body.Form.init(_:)", expected: 0) {
                Benchmark.consume(HTTP.Body.Form(Fixture.coder))
            }
            Self.record("HTTP.Body.Form.contentType", expected: 0) {
                Benchmark.consume(HTTP.Body.Form<Form.Scalar<Swift.String>>.contentType)
            }
            Self.record("HTTP.Body.Form.parse(_:)", expected: 3) {
                var input: [Byte] = [Byte(bitPattern: 0x61), Byte(bitPattern: 0x3D), Byte(bitPattern: 0x31)]
                do {
                    Benchmark.consume(try HTTP.Body.Form(Fixture.coder).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Body.Form.serialize(_:into:)", expected: 4) {
                var buffer: [Byte] = []
                do {
                    Benchmark.consume(try HTTP.Body.Form(Fixture.coder).serialize(Fixture.values, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Body.form(_:)", expected: 0) {
                Benchmark.consume(HTTP.Body.form(Word.self))
            }
            Self.record("HTTP.Body.form(_:in:marks:)", expected: 0) {
                Benchmark.consume(HTTP.Body.form(Word.self, marks: Fixture.values))
            }
            Self.record("HTTP.Body.Marked.serialize(_:into:)", expected: 10) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Body.Marked(Fixture.coder, marks: Fixture.values).serialize(Fixture.values, into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `form queries`() {
            Self.record("HTTP.Query.Form.init(_:_:allowing:)", expected: 0) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder))
            }
            Self.record("HTTP.Query.Form.parse(_:)", expected: 4) {
                var input = Fixture.request
                do {
                    Benchmark.consume(try HTTP.Query.Form(nil, Fixture.coder).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Query.Form.serialize(_:into:)", expected: 4) {
                var buffer = HTTP.Router.Request.blank
                do {
                    Benchmark.consume(try HTTP.Query.Form(nil, Fixture.coder).serialize(Fixture.values, into: &buffer))
                } catch {}
                Benchmark.consume(buffer)
            }
            Self.record("HTTP.Query.form(_:allowing:)", expected: 0) {
                Benchmark.consume(HTTP.Query.form(Word.self))
            }
            Self.record("HTTP.Query.form(_:_:)", expected: 0) {
                Benchmark.consume(HTTP.Query.form("w", Word.self))
            }
        }

        @Test
        func `probe`() {
            Self.record("probe1", expected: 100) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder).atLeast(1, "a") { $0.count })
            }
            Self.record("probe2", expected: 100) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder).atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count })
            }
            Self.record("probe10", expected: 100) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder).atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count })
            }
            Self.record("probe16", expected: 100) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder).atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count })
            }
            Self.record("probe17", expected: 100) {
                Benchmark.consume(HTTP.Query.Form(nil, Fixture.coder).atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count }.atLeast(1, "message_identifier") { $0.count })
            }
        }

        @Test
        func `form segments`() {
            Self.record("HTTP.Segment.form(_:allowing:)", expected: 0) {
                Benchmark.consume(HTTP.Segment.form(Word.self))
            }
            Self.record("HTTP.Segment.Form.serialize(_:into:)", expected: 1) {
                var buffer = HTTP.Router.Request.blank
                do {
                    try HTTP.Segment.Form(Form.Scalar<Swift.String>()).serialize("a", into: &buffer)
                } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a marked body and a form segment are read`() {
            Self.record("HTTP.Body.Marked.parse(_:)", expected: 9) {
                var input = Fixture.marked
                do {
                    Benchmark.consume(try HTTP.Body.Marked(Fixture.coder, marks: ["kind": "x"]).parse(&input))
                } catch {}
            }
            Self.record("HTTP.Segment.Form.parse(_:)", expected: 0) {
                var input = Fixture.segment
                do {
                    Benchmark.consume(try HTTP.Segment.Form(Form.Scalar<Swift.String>()).parse(&input))
                } catch {}
            }
        }
    }
#endif
