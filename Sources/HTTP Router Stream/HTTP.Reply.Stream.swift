#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    import Async_Sequence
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
            writing stream: Async.Sequence.Witness<Part, Failure>,
            as parts: Parts<Part>
        ) -> HTTP.Message.Response<Async.Sequence.Witness<[Byte], HTTP.Router.Error>> {
            .init(
                status: .ok,
                headers: [HTTP.Field(name: .contentType, value: contentType)],
                content: chunks(writing: stream, as: parts)
            )
        }

        private func chunks<Part: Sendable, Failure: HTTP.Failure>(
            writing stream: Async.Sequence.Witness<Part, Failure>,
            as parts: Parts<Part>
        ) -> Async.Sequence.Witness<[Byte], HTTP.Router.Error> {
            Async.Sequence.Witness {
                var iterator = stream.makeAsyncIterator()
                var isEnded = false
                return .init { () async throws(HTTP.Router.Error) -> [Byte]? in
                    guard !isEnded else { return nil }
                    let part: Part?
                    do throws(Failure) {
                        part = try await iterator.next()
                    } catch {
                        isEnded = true
                        return try written(error)
                    }
                    if let part { return try written(part, as: parts) }
                    isEnded = true
                    guard case .word(let word) = end else { return nil }
                    return try frame(word.utf8, named: nil)
                }
            }
        }

        private func written<Part>(_ part: Part, as parts: Parts<Part>) throws(HTTP.Router.Error) -> [Byte] {
            #if AmazonEventStream
                if case .messages(let layouts) = framing { return try Self.bytes(try parts.event(part, layouts)) }
            #endif
            if framing.isBytes {
                guard case .bytes(_, let write) = parts.form else { throw .unprintable }
                return write(part)
            }
            guard case .json(_, let write) = parts.form else { throw .unprintable }
            let json: JSON::JSON
            do throws(JSON::JSON.Error) {
                json = try write(part)
            } catch {
                throw .unprintable
            }
            guard framing == .named || framing == .text else { return try frame(json.serialize(as: [UInt8].self), named: nil) }
            let name: Swift.String
            let data: [UInt8]
            do throws(JSON::JSON.Error) {
                name = try Swift.String.coder.parse(json: json["event"])
                data = framing == .text ? Array(try Swift.String.coder.parse(json: json["data"]).utf8) : json["data"].serialize(as: [UInt8].self)
            } catch {
                throw .unprintable
            }
            return try frame(data, named: name)
        }

        private func written<Failure: HTTP.Failure>(_ failure: Failure) throws(HTTP.Router.Error) -> [Byte] {
            guard !framing.isBytes else { throw .unprintable }
            var refused = HTTP.Router.Response.blank
            try Failure.refusal.serialize(failure, into: &refused)
            #if AmazonEventStream
                if case .messages = framing {
                    let type = refused.headers[Self.errorType].first?.text ?? "error"
                    return try Self.bytes(.exception(type, payload: refused.content ?? []))
                }
            #endif
            let content = refused.content ?? []
            guard framing.isEvents || !content.isEmpty else { throw .unprintable }
            return try frame([UInt8](bitPatterns: content), named: "error")
        }

        #if AmazonEventStream
            private static func bytes(_ event: Amazon.EventStream.Event) throws(HTTP.Router.Error) -> [Byte] {
                do throws(Amazon.EventStream.Error) {
                    return try event.message.bytes()
                } catch {
                    throw .unprintable
                }
            }
        #endif

        private func frame(_ data: some Swift.Collection<UInt8>, named name: Swift.String?) throws(HTTP.Router.Error) -> [Byte] {
            var frame: [Byte] = []
            frame.reserveCapacity(data.count + 64)
            guard framing.isEvents else {
                frame.append(bitPatterns: data)
                frame.append(Byte(bitPattern: 0x0A))
                return frame
            }
            do throws(WHATWG.HTML.Event.Stream.Event.Error) {
                let type = try name.map { name throws(WHATWG.HTML.Event.Stream.Event.Error) in
                    try WHATWG.HTML.Event.Stream.Event.Name(validating: name)
                }
                WHATWG.HTML.Event.Stream.Event.Serializer().serialize(.init(type: type), data: data, into: &frame)
                return frame
            } catch {
                throw .unprintable
            }
        }
    }
#endif
