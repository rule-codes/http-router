#if Multipart
    public import HTTP
    public import HTTP_Router

    extension HTTP.Body.Multipart {

        public enum Error: Swift.Error, Hashable, Sendable {
            case boundary
            case malformed
            case unprintable
        }
    }
#endif
