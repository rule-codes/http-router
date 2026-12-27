#if Form
    public import HTTP
    public import HTTP_Router

    extension HTTP.Segments {

        public struct Template: Sendable, Hashable {

            public let parts: [Part]

            public init(_ parts: [Part]) {
                self.parts = parts
            }

            public init(_ segments: HTTP.Segments) {
                self.init(segments.values.map(Part.segment))
            }
        }
    }

    extension HTTP.Segments.Template: ExpressibleByArrayLiteral {

        public init(arrayLiteral parts: Part...) {
            self.init(parts)
        }
    }

    extension HTTP.Segments.Template {

        public var fields: [Swift.String] {
            parts.compactMap { part in
                guard case .field(let name, _, _) = part else { return nil }
                return name
            }
        }
    }
#endif
