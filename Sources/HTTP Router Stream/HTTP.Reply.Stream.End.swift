#if Stream && Interface && JSON
    public import HTTP
    public import HTTP_Router_Reply
    public import JSON

    extension HTTP.Reply.Stream {

        // UNFROZEN: a vendor may end a stream in another way
        public enum End: Sendable, Hashable {

            case closed

            case word(Swift.String)

            case part(Swift.String, [JSON::JSON])
        }
    }
#endif
