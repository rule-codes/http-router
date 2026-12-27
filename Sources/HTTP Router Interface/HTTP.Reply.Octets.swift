#if Interface
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply
    public import IANA_Media_Types
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Octets: Sendable {

            public let mediaType: HTTP.MediaType

            public init(_ mediaType: HTTP.MediaType = .octetStream) {
                self.mediaType = mediaType
            }

            public init(type: StaticString, subtype: StaticString) {
                self.init(
                    HTTP.MediaType(
                        type: .init(__unchecked: (), rawValue: "\(type)"),
                        subtype: .init(__unchecked: (), rawValue: "\(subtype)")
                    )
                )
            }
        }
    }

    extension HTTP.Reply.Octets: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = [Byte]

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> [Byte] {
            guard input.status.isSuccessful else {
                throw .malformed
            }
            let content = input.content ?? []
            input.content = nil
            return content
        }

        public borrowing func serialize(
            _ output: borrowing [Byte],
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let field: HTTP.Field
            do throws(HTTP.Field.Error) {
                field = try HTTP.Field(contentType: mediaType)
            } catch {
                throw .unprintable
            }
            buffer.status = .ok
            buffer.headers.remove(.contentType)
            buffer.headers.append(field)
            buffer.content = copy output
        }
    }

    extension HTTP.Reply.Octets: Swift.Equatable {}
    extension HTTP.Reply.Octets: Swift.Hashable {}
#endif
