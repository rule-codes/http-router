#if Multipart
    public import Byte
    public import HTTP
    public import HTTP_Router
    public import IANA_Media_Types

    extension HTTP.Body.Multipart {

        public struct Part: Hashable, Sendable {

            public var type: HTTP.MediaType

            public var content: [Byte]

            public init(type: HTTP.MediaType = .octetStream, content: [Byte]) {
                self.type = type
                self.content = content
            }
        }
    }
#endif
