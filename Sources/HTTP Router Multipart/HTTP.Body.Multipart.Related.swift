#if Multipart
    public import HTTP
    public import HTTP_Router

    extension HTTP.Body.Multipart {

        public struct Related<Root> {

            public var root: Root

            public var media: Part

            public init(root: Root, media: Part) {
                self.root = root
                self.media = media
            }
        }
    }

    extension HTTP.Body.Multipart.Related: Sendable where Root: Sendable {}
    extension HTTP.Body.Multipart.Related: Swift.Equatable where Root: Swift.Equatable {}
    extension HTTP.Body.Multipart.Related: Swift.Hashable where Root: Swift.Hashable {}
#endif
