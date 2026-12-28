#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    import Byte
    import HTTP
    import HTTP_Router_Reply
    import Stream
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension HTTP.Reply.Stream {

        enum Frames {

            case events(WHATWG.HTML.Event.Stream.Parser)

            case lines(Stream::Stream.Lines<Swift.String, Never>, rest: ArraySlice<Byte>)

            case bytes

            #if AmazonEventStream
                case messages(Amazon.EventStream.Parser, [Swift.String: Layout])
            #endif
        }
    }

    extension HTTP.Reply.Stream.Frames {

        init(_ framing: HTTP.Reply.Stream.Framing) {
            self =
                switch framing {
                case .events, .named, .text: .events(.init(form: .written))
                case .lines: .lines(.init { line in Self.text(line) }, rest: [])
                case .bytes: .bytes

                #if AmazonEventStream
                    case .messages(let layouts): .messages(.init(), layouts)
                #endif
                }
        }

        mutating func read(_ bytes: [Byte]) -> [HTTP.Reply.Stream.Frame] {
            switch self {
            case .bytes: return bytes.isEmpty ? [] : [.bytes(bytes)]

            case .events(var parser):
                let frames = Self.frames(parser.parse(bytes.map(\.bitPattern)))
                self = .events(parser)
                return frames

            case .lines(var lines, var rest):
                rest += bytes
                var frames: [HTTP.Reply.Stream.Frame] = []
                reading: while !rest.isEmpty {
                    switch lines.decode(rest.span) {
                    case .message(.success(let text), let consumed):
                        frames.append(.text(text, named: nil))
                        rest = rest.dropFirst(Swift.max(0, consumed))

                    case .skipped(let consumed): rest = rest.dropFirst(Swift.max(0, consumed))
                    case .more: break reading
                    }
                }
                self = .lines(lines, rest: rest)
                return frames

            #if AmazonEventStream
                case .messages(var parser, let layouts):
                    parser.append(bytes)
                    var frames: [HTTP.Reply.Stream.Frame] = []
                    do throws(Amazon.EventStream.Error) {
                        while let message = try parser.next() { frames.append(.message(try .init(message), layouts)) }
                    } catch {
                        frames.append(.broken)
                    }
                    self = .messages(parser, layouts)
                    return frames
            #endif
            }
        }

        mutating func finish() -> [HTTP.Reply.Stream.Frame] {
            switch self {
            case .bytes: return []

            case .events(var parser): return Self.frames(parser.parse([0x0A, 0x0A]))

            case .lines(var lines, let rest):
                guard case .success(let text)? = lines.end(rest.span) else { return [] }
                return [.text(text, named: nil)]

            #if AmazonEventStream
                case .messages(let parser, _):
                    do throws(Amazon.EventStream.Error) {
                        try parser.finish()
                        return []
                    } catch {
                        return [.broken]
                    }
            #endif
            }
        }

        private static func text(_ line: Swift.Span<Byte>) -> Swift.String {
            var bytes: [UInt8] = []
            bytes.reserveCapacity(line.count)
            for index in line.indices { bytes.append(line[index].bitPattern) }
            return Swift.String(decoding: bytes, as: UTF8.self)
        }

        private static func frames(_ events: [WHATWG.HTML.Event.Stream.Event]) -> [HTTP.Reply.Stream.Frame] {
            events.compactMap { event in
                let name = event.type.map(\.description).flatMap { $0.isEmpty ? nil : $0 }
                guard let data = event.data else { return name.map { .name($0) } }
                return .text(data, named: name ?? "message")
            }
        }
    }
#endif
