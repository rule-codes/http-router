#if Multipart && Form
    public import Byte
    import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_2045
    import IETF_RFC_2183
    import IETF_RFC_7578
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart {

        public struct Uploading<Value: HTTP.Body.Multipart.Upload>: Sendable {

            public let mark: Form::Form.Pair?

            public init(marking mark: Form::Form.Pair? = nil) {
                self.mark = mark
            }
        }
    }

    extension HTTP.Body.Multipart.Uploading: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Multipart.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .formData }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value {
            throw .boundary
        }

        public func decode(_ input: inout [Byte], as mediaType: HTTP.MediaType) throws(Failure) -> Value {
            let decoded = try HTTP.Body.Multipart().decode(&input, as: mediaType)
            var pairs = decoded.fields.map { Form::Form.Pair($0.name, $0.value) }
            if let mark {
                guard pairs.allSatisfy({ $0.name != mark.name || $0.value == mark.value }) else { throw .malformed }
                pairs.removeAll { $0.name == mark.name }
            }
            let values: Value.Values
            do throws(Form::Form.Error) {
                values = try Value.Values.fields.parse(pairs)
            } catch {
                throw .malformed
            }
            var files: [String: [HTTP.Body.Multipart.File]] = [:]
            for file in decoded.files {
                files[file.fieldName, default: []].append(
                    .init(
                        name: file.filename?.value,
                        type: file.contentType?.mediaType,
                        content: file.content.map(Byte.init(bitPattern:))
                    )
                )
            }
            guard let value = Value(values: values, files: files) else { throw .malformed }
            return value
        }

        public func serialize(_ output: Value, into buffer: inout [Byte]) throws(Failure) {
            _ = try encode(output, into: &buffer)
        }

        public func encode(_ output: Value, into buffer: inout [Byte]) throws(Failure) -> HTTP.MediaType {
            var fields: [IETF.RFC.`7578`.Form.Data.Field] = []
            var files: [IETF.RFC.`7578`.Form.Data.File] = []
            do {
                var pairs = try Value.Values.fields.pairs(output.values)
                if let mark { pairs.append(mark) }
                fields.reserveCapacity(pairs.count)
                for pair in pairs {
                    var type: IETF.RFC.`2045`.ContentType?
                    if let declared = Value.contentTypes[pair.name] { type = try IETF.RFC.`2045`.ContentType(declared) }
                    fields.append(try IETF.RFC.`7578`.Form.Data.Field(name: pair.name, value: pair.value, contentType: type))
                }
                let parts = output.files.sorted(by: { $0.key < $1.key })
                for (field, attached) in parts {
                    for file in attached {
                        var type: IETF.RFC.`2045`.ContentType?
                        if let declared = file.type { type = try IETF.RFC.`2045`.ContentType(declared) }
                        var filename: IETF.RFC.`2183`.Filename?
                        if let name = file.name { filename = try IETF.RFC.`2183`.Filename(name) }
                        files.append(
                            try IETF.RFC.`7578`.Form.Data.File(
                                fieldName: field,
                                filename: filename,
                                contentType: type,
                                content: file.content.map(\.bitPattern)
                            )
                        )
                    }
                }
            } catch {
                throw .unprintable
            }
            return try HTTP.Body.Multipart().encode(.init(fields: fields, files: files), into: &buffer)
        }
    }

    extension HTTP.Body {

        public static func multipart<Value: HTTP.Body.Multipart.Upload>(
            _: Value.Type
        ) -> HTTP.Body.Coded<HTTP.Body.Multipart.Uploading<Value>> {
            .init(.init())
        }

        public static func multipart<Value: HTTP.Body.Multipart.Upload>(
            _: Value.Type,
            marking name: String,
            as value: String
        ) -> HTTP.Body.Coded<HTTP.Body.Multipart.Uploading<Value>> {
            .init(.init(marking: .init(name, value)))
        }
    }

    extension HTTP.Body.Multipart.Uploading: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Multipart.Uploading: Swift.Hashable where Value: Swift.Hashable {}
#endif
