#if Stream && Interface && JSON && AmazonEventStream
    public import HTTP
    public import HTTP_Router_Reply

    extension HTTP.Reply.Stream.Layout {

        // UNFROZEN: a vendor may place an event's payload in another way
        public enum Payload: Sendable, Hashable {

            case whole

            case value(Swift.String)

            case bytes(Swift.String)

            case text(Swift.String)
        }
    }

    extension HTTP.Reply.Stream.Layout.Payload {

        var name: Swift.String? {
            switch self {
            case .whole: nil
            case .value(let name), .bytes(let name), .text(let name): name
            }
        }
    }
#endif
