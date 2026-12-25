#if XML && Either
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply
    import IANA_Media_Types
    public import IETF_RFC_9110
    import Parser
    import Serializer
    public import XML

    extension HTTP.Reply {

        public struct XML<Value>: Sendable {

            public let coder: XML::XML.Coder<Value>

            public let root: XML::XML.Tag

            public init(_ coder: XML::XML.Coder<Value>, as root: XML::XML.Tag) {
                self.coder = coder
                self.root = root
            }

            public init(_ coder: XML::XML.Coder<Value>, as tag: XML::XML.Tag, within root: XML::XML.Tag) {
                let member = XML::XML.Member(tag, coder)
                self.init(
                    .init(
                        read: { (xml: XML::XML) throws(XML::XML.Error) in try member.required(in: xml) },
                        write: { (value: Value, xml: inout XML::XML) throws(XML::XML.Error) in try member.write(value, into: &xml) }
                    ),
                    as: root
                )
            }
        }
    }

    extension HTTP.Reply.XML: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value {
            guard input.status.isSuccessful, var content = input.content else { throw .malformed }
            let value: Value
            do throws(XML::XML.Error) {
                value = try HTTP.Body.XML(coder, as: root).parse(&content)
            } catch {
                throw .malformed
            }
            input.content = nil
            return value
        }

        public borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            var content: [Byte] = []
            let field: HTTP.Field
            do throws(XML::XML.Error) {
                try HTTP.Body.XML(coder, as: root).serialize(copy output, into: &content)
            } catch {
                throw .unprintable
            }
            do throws(HTTP.Field.Error) {
                field = try HTTP.Field(contentType: HTTP.Body.XML<Value>.contentType)
            } catch {
                throw .unprintable
            }
            buffer.headers.remove(.contentType)
            buffer.headers.append(field)
            buffer.content = content
        }
    }
#endif
