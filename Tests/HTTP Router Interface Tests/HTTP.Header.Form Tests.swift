#if Form
    import Coder_Macros
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Header.Form Tests` {

        struct Publish: HTTP.Header.Record, Hashable {

            @Form(arrays: .repeated)
            struct Values: Hashable, Sendable {
                @Named("Upstash-Cron")
                var cron: String
                @Named("Upstash-Retries")
                var retries: Int?
                @Named("Upstash-Callback")
                var callback: String?
                @Named("Upstash-Tags")
                var tags: [String]?
            }

            var values: Values

            var prefixed: [String: [String: String]] = [:]

            static var names: [String] { ["Upstash-Cron", "Upstash-Retries", "Upstash-Callback", "Upstash-Tags"] }

            static var lists: [String] { ["Upstash-Tags"] }

            static var prefixes: [String] { ["Upstash-Callback-", "Upstash-Callback-Forward-"] }
        }

        private func request(_ fields: [(String, String)] = []) throws -> HTTP.Router.Request {
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/publish"))
            for (name, value) in fields {
                request.headers.append(HTTP.Field(name: .init(unchecked: name), value: .init(unchecked: value)))
            }
            return request
        }

        @Test
        func `a record is written as header fields and reads back`() throws {
            let record = Publish(
                values: .init(cron: "* * * * *", retries: 2, callback: "https://example.com", tags: ["a", "b"]),
                prefixed: ["Upstash-Callback-": ["Method": "PUT"], "Upstash-Callback-Forward-": ["Trace": "1"]]
            )
            var request = try request()
            let part = HTTP.Header.record(Publish.self)

            try part.serialize(record, into: &request)

            #expect(
                request.headers.map { "\($0.name): \($0.value.text)" } == [
                    "Upstash-Cron: * * * * *", "Upstash-Retries: 2", "Upstash-Callback: https://example.com",
                    "Upstash-Tags: a,b", "Upstash-Callback-Method: PUT", "Upstash-Callback-Forward-Trace: 1",
                ]
            )
            #expect(try part.parse(&request) == record)
            #expect(request.headers.isEmpty)
        }

        @Test
        func `a name in any case is read, and the longer of two prefixes takes a field`() throws {
            var request = try request([
                ("upstash-cron", "@daily"), ("UPSTASH-CALLBACK-FORWARD-Trace", "1"), ("upstash-callback-Method", "PUT"),
                ("upstash-tags", "a , b"), ("Content-Type", "text/plain"),
            ])

            let record = try HTTP.Header.record(Publish.self).parse(&request)

            #expect(record.values == .init(cron: "@daily", tags: ["a", "b"]))
            #expect(
                record.prefixed == ["Upstash-Callback-": ["Method": "PUT"], "Upstash-Callback-Forward-": ["Trace": "1"]]
            )
            #expect(request.headers.map { $0.name.description } == ["Content-Type"])
        }

        @Test
        func `a missing required field is refused by its name`() throws {
            var request = try request([("Upstash-Retries", "2")])
            #expect(throws: HTTP.Router.Error.refused(.init(.header("Upstash-Cron"), expected: "Publish", reason: "missing"))) { try HTTP.Header.record(Publish.self).parse(&request) }
        }

        @Test(arguments: ["Forward-Trace", ""])
        func `a field that would be read under another name is not written`(suffix: String) throws {
            let record = Publish(values: .init(cron: "@daily"), prefixed: ["Upstash-Callback-": [suffix: "1"]])
            var request = try request()
            #expect(throws: HTTP.Router.Error.unprintable) { try HTTP.Header.record(Publish.self).serialize(record, into: &request) }
        }

        @Test
        func `a prefixed field sent twice is joined, and the fields of one prefix are written in order`() throws {
            var sent = try request([
                ("Upstash-Cron", "@daily"), ("Upstash-Callback-Method", "PUT"), ("Upstash-Callback-Method", "POST"),
            ])
            let part = HTTP.Header.record(Publish.self)

            #expect(try part.parse(&sent).prefixed == ["Upstash-Callback-": ["Method": "PUT, POST"]])

            var written = try request()
            try part.serialize(
                Publish(values: .init(cron: "@daily"), prefixed: ["Upstash-Callback-": ["Timeout": "1", "Method": "PUT"]]),
                into: &written
            )
            #expect(
                written.headers.map { $0.name.description } == ["Upstash-Cron", "Upstash-Callback-Method", "Upstash-Callback-Timeout"]
            )
        }
    }
#endif
