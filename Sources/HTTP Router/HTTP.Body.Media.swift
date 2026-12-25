public import Byte
public import HTTP
public import IANA_Media_Types
import IETF_RFC_9110

extension HTTP.Body {

    public struct Media: Sendable, Hashable {

        public var bytes: [Byte]

        public var contentType: HTTP.MediaType

        public init(_ bytes: [Byte], as contentType: HTTP.MediaType = .octetStream) {
            self.bytes = bytes
            self.contentType = contentType
        }
    }
}
