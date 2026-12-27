#if Form
    import Coder
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Segment.Form Tests` {

        static var even: Map<Int, Int, Form.Error>.Coder<Form.Scalar<Int>> {
            Form.Scalar<Int>()
                .map(
                    to: { value throws(Form.Error) in
                        guard value.isMultiple(of: 2) else { throw .invalid(path: [], value: "\(value)", expected: "even") }
                        return value
                    },
                    from: { $0 }
                )
        }

        @Test
        func `a segment is the form value of its output and reads back the same output`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/numbers"))
            try HTTP.Segment.Form(Form.Scalar<String>(), allowing: .unreserved).serialize("a@b c", into: &request)
            #expect(request.target.reference == "/numbers/a%40b%20c")

            try HTTP.Segment("numbers").parse(&request)
            #expect(try HTTP.Segment.Form(Form.Scalar<String>()).parse(&request) == "a@b c")
        }

        @Test
        func `a segment of a form coded type reads back what it prints`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/numbers"))
            try HTTP.Segment.form(Int.self).serialize(3, into: &request)
            #expect(request.target.reference == "/numbers/3")

            try HTTP.Segment("numbers").parse(&request)
            #expect(try HTTP.Segment.form(Int.self).parse(&request) == 3)
        }

        @Test
        func `a segment the coder refuses is refused with what was expected and not consumed`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/3"))
            #expect(throws: HTTP.Router.Error.refused(.init(.path(1), expected: "even", reason: "invalid value"))) { try HTTP.Segment.Form(Self.even).parse(&request) }
            #expect(try HTTP.Segment.Value<Int>().parse(&request) == 3)
        }

        @Test
        func `a value that is no single text, or that the coder refuses, is not written`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/numbers"))
            let members = HTTP.Segment.form([String: String].self)
            #expect(throws: HTTP.Router.Error.unprintable) { try members.serialize(["a": "b"], into: &request) }
            #expect(throws: HTTP.Router.Error.unprintable) { try members.serialize(["": "b"], into: &request) }
            #expect(request.target.reference == "/numbers")
        }
    }
#endif
