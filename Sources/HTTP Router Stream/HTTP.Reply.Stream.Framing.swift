#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    public import HTTP
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        // UNFROZEN: a vendor may frame the parts of a reply in another way
        public enum Framing: Sendable, Hashable {

            case events

            case named

            case lines

            #if AmazonEventStream
                case messages([Swift.String: HTTP.Reply.Stream.Layout] = [:])
            #endif
        }
    }

    extension HTTP.Reply.Stream.Framing {

        var isEvents: Bool { self == .events || self == .named }

        var media: Swift.String {
            switch self {
            case .events, .named: "text/event-stream"
            case .lines: "application/x-ndjson"

            #if AmazonEventStream
                case .messages: Amazon.EventStream.mediaType
            #endif
            }
        }
    }
#endif
