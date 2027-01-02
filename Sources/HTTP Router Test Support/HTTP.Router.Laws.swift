extension HTTP.Router {
    public enum Laws {}
}

extension HTTP.Router.Laws {
    public static func reads<Routed: HTTP.Routable>(
        _: Routed.Type,
        _ call: Routed.Router.Output
    ) throws(HTTP.Router.Error) -> Bool
    where Routed.Router.Output: Equatable & Copyable & Escapable {
        try Routed.router.call(for: try Routed.router.request(for: call)) == call
    }

    public static func tries<Trying: HTTP.Router.Trying>(
        _ coder: Trying,
        _ output: Trying.Folded.Output
    ) throws(HTTP.Router.Error) -> Bool
    where Trying.Folded.Output: Equatable & Copyable & Escapable {
        var buffer = HTTP.Router.Request.blank
        try coder.serialize(output, into: &buffer)
        var refused: HTTP.Router.Refusal?
        return try coder.parse(&buffer, refused: &refused) == output && refused == nil
    }

    public static func blank<Message: HTTP.Message.`Protocol`>(_: Message.Type) -> Bool {
        let blank = Message.blank
        guard case .none = blank.content else { return false }
        return blank.headers.isEmpty
    }

    public static func encodes<Body: HTTP.Body.Coder.`Protocol`>(
        _ coder: Body,
        _ output: Body.Output
    ) throws(Body.Failure) -> Bool
    where Body.Output: Equatable {
        var buffer: [Byte] = []
        let mediaType = try coder.encode(output, into: &buffer)
        return try coder.decode(&buffer, as: mediaType) == output
    }
}
