#if Stream && Interface && JSON
    import Byte
    public import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    public import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension HTTP.Reply {

        public struct Stream: Sendable, Hashable {

            public let framing: Framing

            public let end: End

            public init(_ framing: Framing, end: End = .closed) {
                self.framing = framing
                self.end = end
            }
        }
    }

    extension HTTP.Reply.Stream {

        var contentType: HTTP.Field.Value { .init(unchecked: framing.isEvents ? "text/event-stream" : "application/x-ndjson") }

        func reads(_ headers: HTTP.Message.Headers) -> Bool {
            guard framing.isEvents, let type = headers[.contentType].last else { return true }
            return type.text.lowercased().hasPrefix("text/event-stream")
        }

        func response<Part: JSON::JSON.Coded & Sendable, Failure: HTTP.Failure>(
            writing parts: HTTP.Stream<Part, Failure>
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            var content: [UInt8] = []
            var iterator = parts.makeAsyncIterator()
            while true {
                let part: Part?
                do throws(Failure) {
                    part = try await iterator.next()
                } catch {
                    content += try written(error)
                    break
                }
                guard let part else {
                    if case .word(let word) = end { content += try frame(word, named: nil) }
                    break
                }
                content += try written(part)
            }
            return .init(
                status: .ok,
                headers: [HTTP.Field(name: .contentType, value: contentType)],
                content: content.map(Byte.init(bitPattern:))
            )
        }

        private func written<Part: JSON::JSON.Coded>(_ part: Part) throws(HTTP.Router.Error) -> [UInt8] {
            let json: JSON::JSON
            do throws(JSON::JSON.Error) {
                json = try Part.coder.json(part)
            } catch {
                throw .unprintable
            }
            guard framing == .named else { return try frame(json.serialize(), named: nil) }
            let name: Swift.String
            do throws(JSON::JSON.Error) {
                name = try Swift.String.coder.parse(json: json["event"])
            } catch {
                throw .unprintable
            }
            return try frame(json["data"].serialize(), named: name)
        }

        private func written<Failure: HTTP.Failure>(_ failure: Failure) throws(HTTP.Router.Error) -> [UInt8] {
            var refused = HTTP.Router.Response.blank
            try Failure.refusal.serialize(failure, into: &refused)
            let text = Swift.String(decoding: (refused.content ?? []).map(\.bitPattern), as: UTF8.self)
            guard framing.isEvents || !text.isEmpty else { throw .unprintable }
            return try frame(text, named: "error")
        }

        private func frame(_ text: Swift.String, named name: Swift.String?) throws(HTTP.Router.Error) -> [UInt8] {
            guard framing.isEvents else { return Array(text.utf8) + [0x0A] }
            do throws(WHATWG.HTML.Event.Stream.Event.Error) {
                let type = try name.map { name throws(WHATWG.HTML.Event.Stream.Event.Error) in
                    try WHATWG.HTML.Event.Stream.Event.Name(validating: name)
                }
                return WHATWG.HTML.Event.Stream.Event(type: type, data: text).bytes
            } catch {
                throw .unprintable
            }
        }
    }
#endif
