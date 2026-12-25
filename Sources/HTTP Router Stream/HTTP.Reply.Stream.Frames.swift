#if Stream && Interface && JSON
    import Byte
    import HTTP
    import HTTP_Router_Reply
    import Stream
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension HTTP.Reply.Stream {

        enum Frames {

            case events(WHATWG.HTML.Event.Stream.Parser)

            case lines(Stream::Stream.Lines<Swift.String, Never>, rest: [Byte])
        }
    }

    extension HTTP.Reply.Stream.Frames {

        init(_ framing: HTTP.Reply.Stream.Framing) {
            self =
                switch framing {
                case .events, .named: .events(.init())
                case .lines: .lines(.init { line in Self.text(line) }, rest: [])
                }
        }

        mutating func read(_ bytes: [Byte]) -> [HTTP.Reply.Stream.Frame] {
            switch self {
            case .events(var parser):
                let frames = Self.frames(parser.parse(bytes.map(\.bitPattern)))
                self = .events(parser)
                return frames

            case .lines(var lines, var rest):
                rest += bytes
                var frames: [HTTP.Reply.Stream.Frame] = []
                var start = 0
                reading: while start < rest.count {
                    switch lines.decode(rest.span.extracting(start...)) {
                    case .message(.success(let text), let consumed):
                        frames.append(.init(name: nil, text: text))
                        start += consumed

                    case .skipped(let consumed): start += consumed
                    case .more: break reading
                    }
                }
                rest.removeFirst(start)
                self = .lines(lines, rest: rest)
                return frames
            }
        }

        mutating func finish() -> [HTTP.Reply.Stream.Frame] {
            switch self {
            case .events(var parser): return Self.frames(parser.parse([0x0A, 0x0A]))

            case .lines(var lines, let rest):
                guard case .success(let text)? = lines.end(rest.span) else { return [] }
                return [.init(name: nil, text: text)]
            }
        }

        private static func text(_ line: Swift.Span<Byte>) -> Swift.String {
            Swift.String(decoding: line.indices.map { line[$0].bitPattern }, as: UTF8.self)
        }

        private static func frames(_ events: [WHATWG.HTML.Event.Stream.Event]) -> [HTTP.Reply.Stream.Frame] {
            events.compactMap { event in event.data.map { .init(name: event.type?.description, text: $0) } }
        }
    }
#endif
