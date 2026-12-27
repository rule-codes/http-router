#if Multipart
    public import Byte
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart.Related {

        public struct Part: Hashable, Sendable {

            public var type: HTTP.MediaType

            public var content: [Byte]

            public init(type: HTTP.MediaType, content: [Byte]) {
                self.type = type
                self.content = content
            }
        }
    }
#endif
