#if Arguments && Form && JSON
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Reply
    public import JSON

    extension HTTP.Reply.Nothing: JSON::JSON.Coded {

        public static var coder: HTTP.Reply.Nothing.JSON { .init() }
    }

    extension HTTP.Reply.Nothing {

        public struct JSON: Sendable {

            public init() {}
        }
    }

    extension HTTP.Reply.Nothing.JSON: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Output = HTTP.Reply.Nothing

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public var shape: JSON::JSON.Shape { .object([]) }

        public func parse(_ input: inout Input) throws(Failure) -> HTTP.Reply.Nothing {
            _ = try JSON::JSON.coder.parse(&input)
            return HTTP.Reply.Nothing()
        }

        public func serialize(_ output: borrowing HTTP.Reply.Nothing, into buffer: inout Buffer) throws(Failure) {
            JSON::JSON.Encode.encode(JSON::JSON.object([]).value, into: &buffer)
        }
    }

    extension HTTP.Reply.Nothing.JSON: Swift.Equatable {}
    extension HTTP.Reply.Nothing.JSON: Swift.Hashable {}
#endif
