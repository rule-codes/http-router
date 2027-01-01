#if Stream && Interface && JSON
    import HTTP
    import HTTP_Router_Reply
    import JSON

    extension HTTP.Reply.Stream {

        protocol Coding<Part>: SendableMetatype {

            associatedtype Part

            static func read(_ json: JSON::JSON) throws(JSON::JSON.Error) -> Part

            static func write(_ part: Part) throws(JSON::JSON.Error) -> JSON::JSON
        }
    }
#endif
