#if Multipart && Form
    public import Byte
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_7578
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart {

        public struct Form<Value: Form::Form.Coding> {

            public let coder: Value

            public init(_ coder: Value) {
                self.coder = coder
            }
        }
    }

    extension HTTP.Body.Multipart.Form: Sendable where Value: Sendable {}

    extension HTTP.Body.Multipart.Form: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value.Output

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Multipart.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .formData }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value.Output {
            throw .boundary
        }

        public func decode(_ input: inout [Byte], as mediaType: HTTP.MediaType) throws(Failure) -> Value.Output {
            let decoded = try HTTP.Body.Multipart().decode(&input, as: mediaType)
            do throws(Form::Form.Error) {
                return try coder.parse(decoded.fields.map { Form::Form.Pair($0.name, $0.value) })
            } catch {
                throw .malformed
            }
        }

        public func serialize(_ output: Value.Output, into buffer: inout [Byte]) throws(Failure) {
            _ = try encode(output, into: &buffer)
        }

        public func encode(_ output: Value.Output, into buffer: inout [Byte]) throws(Failure) -> HTTP.MediaType {
            var fields: [IETF.RFC.`7578`.Form.Data.Field] = []
            do {
                for pair in try coder.pairs(output) {
                    fields.append(try IETF.RFC.`7578`.Form.Data.Field(name: pair.name, value: pair.value))
                }
            } catch {
                throw .unprintable
            }
            return try HTTP.Body.Multipart().encode(IETF.RFC.`7578`.Form.Data.Decoded(fields: fields, files: []), into: &buffer)
        }
    }

    extension HTTP.Body {

        public static func multipart<Value: Form::Form.Coded>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.Multipart.Form<Value.Fields>> {
            .init(.init(Value.fields))
        }
    }

    extension HTTP.Body.Multipart.Form: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Multipart.Form: Swift.Hashable where Value: Swift.Hashable {}
#endif
