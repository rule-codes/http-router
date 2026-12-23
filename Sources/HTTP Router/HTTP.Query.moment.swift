#if Time
    import Coder
    public import HTTP
    import Map
    public import Time

    extension HTTP.Query {

        public static func moment(_ name: Swift.String) -> some HTTP.Router.`Protocol`<Time.Instant> {
            HTTP.Query.Field<Swift.Int64>(name).map(
                to: { Time.Instant(secondsSinceUnixEpoch: $0) },
                from: { $0.seconds }
            )
        }
    }
#endif
