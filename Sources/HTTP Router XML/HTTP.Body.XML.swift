#if XML
    public import Byte
    import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import IETF_RFC_9110
    public import XML

    extension HTTP.Body {

        public struct XML<Value> {

            public let coder: XML::XML.Coder<Value>

            public let root: XML::XML.Tag

            public let contentType: HTTP.MediaType

            public init(_ coder: XML::XML.Coder<Value>, as root: XML::XML.Tag) {
                self.coder = coder
                self.root = root
                self.contentType = Self.contentType
            }

            public init(
                _ coder: XML::XML.Coder<Value>,
                as root: XML::XML.Tag,
                type: StaticString,
                subtype: StaticString,
                parameters: [(name: StaticString, value: String)] = []
            ) {
                self.coder = coder
                self.root = root
                self.contentType = HTTP.MediaType(
                    type: .init(__unchecked: (), rawValue: "\(type)"),
                    subtype: .init(__unchecked: (), rawValue: "\(subtype)"),
                    parameters: parameters.map { .init(name: .init(__unchecked: (), rawValue: "\($0.name)"), value: $0.value) }
                )
            }
        }
    }

    extension HTTP.Body.XML: Sendable {}

    extension HTTP.Body.XML: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value

        public typealias Buffer = [Byte]

        public typealias Failure = XML::XML.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .xmlApp }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value {
            let element = try XML::XML.parse(input.map(\.bitPattern)).root
            guard element.element.name == root.name.local else { throw .elementNotFound(name: root.name.local) }
            let value = try coder.read(element)
            input = []
            return value
        }

        public func serialize(_ output: Value, into buffer: inout [Byte]) throws(Failure) {
            let document = XML::XML.Document(version: .v1_0, root: try coder.element(output, as: root))
            buffer.append(contentsOf: try document.serialize.bytes().map(Byte.init(bitPattern:)))
        }
    }
#endif
