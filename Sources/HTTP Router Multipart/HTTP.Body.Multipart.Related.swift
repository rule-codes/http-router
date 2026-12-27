#if Multipart
    public import HTTP
    public import HTTP_Router

    extension HTTP.Body.Multipart {

        public struct Related: Hashable, Sendable {

            public var root: Part

            public var media: Part

            public init(root: Part, media: Part) {
                self.root = root
                self.media = media
            }
        }
    }
#endif
