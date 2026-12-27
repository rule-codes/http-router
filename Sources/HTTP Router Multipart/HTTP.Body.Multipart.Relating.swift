#if Multipart
    public import Byte
    import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_2045
    import IETF_RFC_2046
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart {

        public struct Relating: Sendable {

            public init() {}
        }
    }

    extension HTTP.Body.Multipart.Relating: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = HTTP.Body.Multipart.Related

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Multipart.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType {
            .init(type: HTTP.MediaType.formData.type, subtype: .init(__unchecked: (), rawValue: "related"))
        }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Output {
            throw .boundary
        }

        public func decode(_ input: inout [Byte], as mediaType: HTTP.MediaType) throws(Failure) -> Output {
            guard let text = mediaType.parameter(.boundary) else { throw .boundary }
            let boundary: IETF.RFC.`2046`.Boundary
            do throws(IETF.RFC.`2046`.Boundary.Error) {
                boundary = try IETF.RFC.`2046`.Boundary(text)
            } catch {
                throw .boundary
            }
            let multipart: IETF.RFC.`2046`.Multipart
            do throws(IETF.RFC.`2046`.Multipart.Error) {
                multipart = try IETF.RFC.`2046`.Multipart(binary: input, boundary: boundary, subtype: .related)
            } catch {
                throw .malformed
            }
            guard multipart.parts.count == 2 else { throw .malformed }
            let output = Output(
                root: try Self.part(multipart.parts[0]),
                media: try Self.part(multipart.parts[1])
            )
            input = []
            return output
        }

        public func serialize(_ output: Output, into buffer: inout [Byte]) throws(Failure) {
            _ = try encode(output, into: &buffer)
        }

        public func encode(_ output: Output, into buffer: inout [Byte]) throws(Failure) -> HTTP.MediaType {
            let parts = [output.root, output.media]
            for (boundary, mediaType) in Self.boundaries {
                let delimiter = [Byte](utf8: "--" + boundary.description)
                if parts.contains(where: { $0.content.contains(delimiter) }) { continue }
                for part in parts {
                    var headers = IETF.RFC.`2046`.BodyPart.Headers()
                    do {
                        headers.contentType = try IETF.RFC.`2045`.ContentType(part.type.description)
                    } catch {
                        throw .unprintable
                    }
                    IETF.RFC.`2046`.Multipart.write(headers, content: part.content, boundary: boundary, into: &buffer)
                }
                IETF.RFC.`2046`.Multipart.close(boundary, into: &buffer)
                return mediaType
            }
            throw .unprintable
        }

        private static func part(_ part: IETF.RFC.`2046`.BodyPart) throws(Failure) -> HTTP.Body.Multipart.Related.Part {
            guard let type = part.contentType?.mediaType else { throw .malformed }
            return .init(type: type, content: [Byte](part.content))
        }

        private static let boundaries: [(IETF.RFC.`2046`.Boundary, HTTP.MediaType)] = (0...16).compactMap { index in
            let text = index == 0 ? "related-boundary" : "related-boundary-\(index)"
            guard let boundary = IETF.RFC.`2046`.Boundary(rawValue: text) else { return nil }
            var mediaType = contentType
            mediaType.parameters.append(HTTP.MediaType.Parameter(name: .boundary, value: text))
            return (boundary, mediaType)
        }
    }

    extension HTTP.Body {

        public static var related: HTTP.Body.Coded<HTTP.Body.Multipart.Relating> {
            .init(.init())
        }
    }

    extension HTTP.Body.Multipart.Relating: Swift.Equatable {}
    extension HTTP.Body.Multipart.Relating: Swift.Hashable {}
#endif
