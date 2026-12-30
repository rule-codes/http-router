#if Multipart
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_2045
    import IETF_RFC_2046
    public import IETF_RFC_9110

    extension HTTP.Body.Multipart {

        public struct Relating<Root: HTTP.Body.Coder.`Protocol`> {

            public let root: Root

            public init(_ root: Root) {
                self.root = root
            }
        }
    }

    extension HTTP.Body.Multipart.Relating: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = HTTP.Body.Multipart.Related<Root.Output>

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Multipart.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { HTTP.Body.Multipart.related }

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
            let first = try Self.part(multipart.parts[0])
            let second = try Self.part(multipart.parts[1])
            let expected = root.contentType
            guard first.type.type == expected.type, first.type.subtype == expected.subtype else { throw .malformed }
            var content = first.content
            let value: Root.Output
            do throws(Root.Failure) {
                value = try root.decode(&content, as: first.type)
            } catch {
                throw .malformed
            }
            let output = Output(root: value, media: second)
            input = []
            return output
        }

        public func serialize(_ output: Output, into buffer: inout [Byte]) throws(Failure) {
            _ = try encode(output, into: &buffer)
        }

        public func encode(_ output: Output, into buffer: inout [Byte]) throws(Failure) -> HTTP.MediaType {
            var content: [Byte] = []
            let type: HTTP.MediaType
            do throws(Root.Failure) {
                type = try self.root.encode(output.root, into: &content)
            } catch {
                throw .unprintable
            }
            let root: IETF.RFC.`2046`.BodyPart.Headers
            let media: IETF.RFC.`2046`.BodyPart.Headers
            do throws(IETF.RFC.`2045`.ContentType.Error) {
                root = .init(contentType: try IETF.RFC.`2045`.ContentType(type.description))
                media = .init(contentType: try IETF.RFC.`2045`.ContentType(output.media.type.description))
            } catch {
                throw .unprintable
            }
            for (boundary, delimiter, mediaType) in HTTP.Body.Multipart.delimiters
            where !Self.holds(delimiter, in: content) && !Self.holds(delimiter, in: output.media.content) {
                IETF.RFC.`2046`.Multipart.write(root, content: content, boundary: boundary, into: &buffer)
                IETF.RFC.`2046`.Multipart.write(media, content: output.media.content, boundary: boundary, into: &buffer)
                IETF.RFC.`2046`.Multipart.close(boundary, into: &buffer)
                return mediaType
            }
            throw .unprintable
        }

        private static func holds(_ delimiter: [Byte], in content: [Byte]) -> Swift.Bool {
            content.indices.contains { content[$0...].starts(with: delimiter) }
        }

        private static func part(_ part: IETF.RFC.`2046`.BodyPart) throws(Failure) -> HTTP.Body.Multipart.Part {
            guard let type = part.contentType?.mediaType else { throw .malformed }
            return .init(type: type, content: [Byte](part.content))
        }
    }

    extension HTTP.Body.Multipart {

        fileprivate static var related: HTTP.MediaType {
            .init(type: HTTP.MediaType.formData.type, subtype: .init(__unchecked: (), rawValue: "related"))
        }

        fileprivate static let delimiters: [(IETF.RFC.`2046`.Boundary, [Byte], HTTP.MediaType)] = (0...16).compactMap { index in
            IETF.RFC.`2046`.Boundary(rawValue: index == 0 ? "related-boundary" : "related-boundary-\(index)").map { boundary in
                var mediaType = related
                mediaType.parameters.append(HTTP.MediaType.Parameter(name: .boundary, value: boundary.description))
                return (boundary, [Byte](utf8: "--" + boundary.description), mediaType)
            }
        }
    }

    extension HTTP.Body {

        public static func related<Root: HTTP.Body.Coder.`Protocol`>(
            _ root: Root
        ) -> HTTP.Body.Coded<HTTP.Body.Multipart.Relating<Root>> {
            .init(.init(root))
        }
    }

    extension HTTP.Body.Multipart.Relating: Sendable where Root: Sendable {}
    extension HTTP.Body.Multipart.Relating: Swift.Equatable where Root: Swift.Equatable {}
    extension HTTP.Body.Multipart.Relating: Swift.Hashable where Root: Swift.Hashable {}
#endif
