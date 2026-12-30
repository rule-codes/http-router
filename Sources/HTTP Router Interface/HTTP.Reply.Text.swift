#if Interface
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply
    public import IANA_Media_Types
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Text: Sendable {

            public let mediaType: HTTP.MediaType

            public init(_ mediaType: HTTP.MediaType = .plain) {
                self.mediaType = mediaType
            }
        }
    }

    extension HTTP.Reply.Text: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = String

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> String {
            var attempt = input
            let content = try HTTP.Reply.Octets(mediaType).parse(&attempt)
            guard let text = String(validating: content.map({ $0.bitPattern }), as: UTF8.self) else {
                throw .malformed
            }
            input = attempt
            return text
        }

        public borrowing func serialize(
            _ output: borrowing String,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            try HTTP.Reply.Octets(mediaType).serialize(output.utf8.map(Byte.init(bitPattern:)), into: &buffer)
        }
    }

    extension HTTP.Reply.Text: Swift.Equatable {}
    extension HTTP.Reply.Text: Swift.Hashable {}
#endif
