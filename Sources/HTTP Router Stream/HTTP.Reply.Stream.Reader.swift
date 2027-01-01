#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import JSON

    extension HTTP.Reply.Stream {

        struct Reader<Part, Failure: HTTP.Failure> {

            let stream: HTTP.Reply.Stream

            let parts: Parts<Part>

            var frames: Frames

            var waiting: ArraySlice<Frame> = []

            var isDrained = false

            var isEnded = false

            init(_ stream: HTTP.Reply.Stream, _ parts: Parts<Part>) {
                self.stream = stream
                self.parts = parts
                self.frames = Frames(stream.framing)
            }
        }
    }

    extension HTTP.Reply.Stream.Reader {

        mutating func next(_ pull: () async throws(Failure) -> [Byte]?) async throws(Failure) -> Part? {
            while !isEnded {
                if let frame = waiting.popFirst() {
                    switch frame {
                    case .bytes(let chunk):
                        guard case .bytes(let read, _) = parts.form else { throw .unreadable(.malformed) }
                        return read(chunk)

                    case .text(let text, let name):
                        if case .word(text) = stream.end { return nil }
                        return try part(text, named: name)

                    case .name(let name):
                        guard stream.framing == .named || stream.framing == .text,
                            case .part("event", let names) = stream.end, names.contains(.string(name))
                        else { continue }
                        isEnded = true
                        continue

                    case .broken: throw isDrained ? Self.cut : .unreadable(.malformed)

                    #if AmazonEventStream
                        case .message(let event, let layouts):
                            guard let part = try part(event, layouts) else { continue }
                            return part
                    #endif
                    }
                }
                guard !isDrained else {
                    guard stream.end == .closed else { throw Self.cut }
                    return nil
                }
                if let bytes = try await pull() {
                    waiting = ArraySlice(frames.read(bytes))
                } else {
                    isDrained = true
                    waiting = ArraySlice(frames.finish())
                }
            }
            return nil
        }

        private static var cut: Failure { .unreachable(HTTP.Reply.Stream.Cut()) }

        private mutating func part(_ text: Swift.String, named name: Swift.String?) throws(Failure) -> Part {
            let isError = stream.framing.isEvents && name == "error"
            let data: JSON::JSON
            if stream.framing == .text {
                data = .string(text)
            } else {
                do throws(JSON::JSON.Error) {
                    data = try .parse(text)
                } catch {
                    if isError { throw .interrupted(by: Self.bytes(text)) }
                    if isDrained { throw Self.cut }
                    guard stream.framing == .named else { throw .unreadable(.malformed) }
                    data = .string(text)
                }
            }
            if isError || (stream.framing != .text && !data["error"].isNull) { throw .interrupted(by: Self.bytes(text)) }
            let json =
                if let name, stream.framing == .named || stream.framing == .text {
                    JSON::JSON.object([("event", .string(name)), ("data", data)])
                } else {
                    data
                }
            if case .part(let property, let values) = stream.end, values.contains(json[property]) { isEnded = true }
            guard case .json(let coding) = parts.form else { throw .unreadable(.malformed) }
            do throws(JSON::JSON.Error) {
                return try coding.read(json)
            } catch {
                throw .unreadable(.malformed)
            }
        }

        #if AmazonEventStream
            private mutating func part(
                _ event: Amazon.EventStream.Event,
                _ layouts: [Swift.String: HTTP.Reply.Stream.Layout]
            ) throws(Failure) -> Part? {
                switch event {
                case .event(Amazon.EventStream.Event.initialResponse, _): return nil

                case .event(let name, let message):
                    if case .part("event", let names) = stream.end, names.contains(.string(name)) { isEnded = true }
                    do throws(HTTP.Router.Error) {
                        return try parts.read(name, message, layouts[name] ?? .init())
                    } catch {
                        throw .unreadable(error)
                    }

                case .exception(let name, let message): throw .interrupted(by: HTTP.Reply.Stream.Parts<Part>.refusal(name, message.payload))

                case .error(let code, let message):
                    let refusal: HTTP.Router.Response
                    do throws(HTTP.Router.Error) {
                        refusal = try parts.refusal(code, message: message)
                    } catch {
                        throw .unreadable(error)
                    }
                    throw .interrupted(by: refusal)
                }
            }
        #endif

        private static func bytes(_ text: Swift.String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }
    }
#endif
