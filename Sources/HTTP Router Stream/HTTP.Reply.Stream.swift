#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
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

        var contentType: HTTP.Field.Value { .init(unchecked: framing.media) }

        func reads(_ headers: HTTP.Message.Headers) -> Bool {
            guard framing != .lines, !framing.isBytes, let type = headers[.contentType].last else { return true }
            return type.text.lowercased().hasPrefix(framing.media)
        }

        func response<Part: Sendable, Failure: HTTP.Failure>(
            writing stream: HTTP.Stream<Part, Failure>,
            as parts: Parts<Part>
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            var content: [UInt8] = []
            var iterator = stream.makeAsyncIterator()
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
                content += try written(part, as: parts)
            }
            return .init(
                status: .ok,
                headers: [HTTP.Field(name: .contentType, value: contentType)],
                content: content.map(Byte.init(bitPattern:))
            )
        }

        private func written<Part>(_ part: Part, as parts: Parts<Part>) throws(HTTP.Router.Error) -> [UInt8] {
            #if AmazonEventStream
                if case .messages(let layouts) = framing { return try Self.bytes(try parts.event(part, layouts)) }
            #endif
            if framing.isBytes {
                guard case .bytes(_, let write) = parts.form else { throw .unprintable }
                return write(part).map(\.bitPattern)
            }
            guard case .json(_, let write) = parts.form else { throw .unprintable }
            let json: JSON::JSON
            do throws(JSON::JSON.Error) {
                json = try write(part)
            } catch {
                throw .unprintable
            }
            guard framing == .named || framing == .text else { return try frame(json.serialize(), named: nil) }
            let name: Swift.String
            let data: Swift.String
            do throws(JSON::JSON.Error) {
                name = try Swift.String.coder.parse(json: json["event"])
                data = framing == .text ? try Swift.String.coder.parse(json: json["data"]) : json["data"].serialize()
            } catch {
                throw .unprintable
            }
            return try frame(data, named: name)
        }

        private func written<Failure: HTTP.Failure>(_ failure: Failure) throws(HTTP.Router.Error) -> [UInt8] {
            guard !framing.isBytes else { throw .unprintable }
            var refused = HTTP.Router.Response.blank
            try Failure.refusal.serialize(failure, into: &refused)
            #if AmazonEventStream
                if case .messages = framing {
                    let type = refused.headers[Self.errorType].first?.text ?? "error"
                    return try Self.bytes(.exception(type, payload: refused.content ?? []))
                }
            #endif
            let text = Swift.String(decoding: (refused.content ?? []).map(\.bitPattern), as: UTF8.self)
            guard framing.isEvents || !text.isEmpty else { throw .unprintable }
            return try frame(text, named: "error")
        }

        #if AmazonEventStream
            private static func bytes(_ event: Amazon.EventStream.Event) throws(HTTP.Router.Error) -> [UInt8] {
                do throws(Amazon.EventStream.Error) {
                    return try event.message.bytes().map(\.bitPattern)
                } catch {
                    throw .unprintable
                }
            }
        #endif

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
