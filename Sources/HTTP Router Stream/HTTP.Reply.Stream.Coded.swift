#if Stream && Interface && JSON
    import HTTP
    import HTTP_Router_Reply
    import JSON

    extension HTTP.Reply.Stream {

        enum Coded<Part: JSON::JSON.Coded & Sendable> {}
    }

    extension HTTP.Reply.Stream.Coded: HTTP.Reply.Stream.Coding {

        static func read(_ json: JSON::JSON) throws(JSON::JSON.Error) -> Part { try Part.coder.parse(json: json) }

        static func write(_ part: Part) throws(JSON::JSON.Error) -> JSON::JSON { try Part.coder.json(part) }
    }
#endif
