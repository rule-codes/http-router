#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    public import HTTP
    public import IETF_RFC_9110
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        // UNFROZEN: a vendor may frame the parts of a reply in another way
        public enum Framing: Sendable, Hashable {

            case events

            case named

            case text

            case lines

            case bytes(HTTP.MediaType)

            #if AmazonEventStream
                case messages([Swift.String: HTTP.Reply.Stream.Layout] = [:])
            #endif
        }
    }

    extension HTTP.Reply.Stream.Framing {

        public static func bytes(type: Swift.StaticString, subtype: Swift.StaticString) -> Self {
            .bytes(
                HTTP.MediaType(
                    type: .init(__unchecked: (), rawValue: "\(type)"),
                    subtype: .init(__unchecked: (), rawValue: "\(subtype)")
                )
            )
        }

        var isEvents: Bool { self == .events || self == .named || self == .text }

        var isBytes: Bool {
            guard case .bytes = self else { return false }
            return true
        }

        var media: Swift.String {
            switch self {
            case .events, .named, .text: "text/event-stream"
            case .lines: "application/x-ndjson"
            case .bytes(let type): type.description

            #if AmazonEventStream
                case .messages: Amazon.EventStream.mediaType
            #endif
            }
        }
    }
#endif
