#if Multipart
    public import Byte
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart {

        public struct File: Hashable, Sendable {

            public var name: String?

            public var type: HTTP.MediaType?

            public var content: [Byte]

            public init(name: String? = nil, type: HTTP.MediaType? = nil, content: [Byte]) {
                self.name = name
                self.type = type
                self.content = content
            }
        }
    }
#endif
