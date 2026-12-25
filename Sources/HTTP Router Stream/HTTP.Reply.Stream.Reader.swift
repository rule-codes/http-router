#if Stream && Interface && JSON
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import JSON

    extension HTTP.Reply.Stream {

        struct Reader<Part: JSON::JSON.Coded, Failure: HTTP.Failure> {

            let stream: HTTP.Reply.Stream

            var frames: Frames

            var waiting: ArraySlice<Frame> = []

            var isDrained = false

            var isEnded = false

            init(_ stream: HTTP.Reply.Stream) {
                self.stream = stream
                self.frames = Frames(stream.framing)
            }
        }
    }

    extension HTTP.Reply.Stream.Reader {

        mutating func next(_ pull: () async throws(Failure) -> [Byte]?) async throws(Failure) -> Part? {
            while !isEnded {
                if let frame = waiting.popFirst() {
                    if case .word(frame.text) = stream.end { return nil }
                    return try part(frame)
                }
                guard !isDrained else {
                    guard stream.end == .closed else { throw Self.cut }
                    return nil
                }
                if let bytes = try await pull() {
                    waiting = frames.read(bytes)[...]
                } else {
                    isDrained = true
                    waiting = frames.finish()[...]
                }
            }
            return nil
        }

        private static var cut: Failure { .unreachable(HTTP.Reply.Stream.Cut()) }

        private mutating func part(_ frame: HTTP.Reply.Stream.Frame) throws(Failure) -> Part {
            let isError = stream.framing.isEvents && frame.name == "error"
            let data: JSON::JSON
            do throws(JSON::JSON.Error) {
                data = try .parse(frame.text)
            } catch {
                if isError { throw .interrupted(by: Self.bytes(frame.text)) }
                if isDrained { throw Self.cut }
                guard stream.framing == .named else { throw .unreadable(.malformed) }
                data = .string(frame.text)
            }
            if isError || !data["error"].isNull { throw .interrupted(by: Self.bytes(frame.text)) }
            let json = stream.framing == .named ? JSON::JSON.object([("event", .string(frame.name ?? "message")), ("data", data)]) : data
            if case .part(let property, let values) = stream.end, values.contains(json[property]) { isEnded = true }
            do throws(JSON::JSON.Error) {
                return try Part.coder.parse(json: json)
            } catch {
                throw .unreadable(.malformed)
            }
        }

        private static func bytes(_ text: Swift.String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }
    }
#endif
