#if Sealed
    public import HTTP
    public import HTTP_Router
    public import Random

    extension HTTP.Body.Sealed {

        public enum Error: Swift.Error {
            case malformed
            case forged
            case random(Random.Error)
            case inner(Inner.Failure)
        }
    }
#endif
