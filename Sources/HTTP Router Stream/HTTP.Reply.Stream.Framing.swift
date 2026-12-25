#if Stream && Interface && JSON
    public import HTTP
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        // UNFROZEN: a vendor may frame the parts of a reply in another way
        public enum Framing: Sendable, Hashable {

            case events

            case named

            case lines
        }
    }

    extension HTTP.Reply.Stream.Framing {

        var isEvents: Bool { self != .lines }
    }
#endif
