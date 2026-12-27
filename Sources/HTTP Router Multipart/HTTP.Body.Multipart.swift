#if Multipart
    public import Byte
    import Coder
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    import IETF_RFC_2046
    public import IETF_RFC_7578
    public import IETF_RFC_9110

    extension HTTP.Body {

        public struct Multipart: Sendable {

            public init() {}
        }
    }

    extension HTTP.Body.Multipart: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = IETF.RFC.`7578`.Form.Data.Decoded

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Multipart.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .formData }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Output {
            throw .boundary
        }

        public func decode(_ input: inout [Byte], as mediaType: HTTP.MediaType) throws(Failure) -> Output {
            guard let text = mediaType.parameter(.boundary) else {
                throw .boundary
            }
            let boundary: IETF.RFC.`2046`.Boundary
            do throws(IETF.RFC.`2046`.Boundary.Error) {
                boundary = try IETF.RFC.`2046`.Boundary(text)
            } catch {
                throw .boundary
            }
            let multipart: IETF.RFC.`2046`.Multipart
            do throws(IETF.RFC.`2046`.Multipart.Error) {
                multipart = try IETF.RFC.`2046`.Multipart(binary: input, boundary: boundary, subtype: .formData)
            } catch {
                throw .malformed
            }
            let output: Output
            do throws(IETF.RFC.`7578`.Form.Data.Decoded.Error) {
                output = try Output(multipart)
            } catch {
                throw .malformed
            }
            input = []
            return output
        }

        public func serialize(_ output: Output, into buffer: inout [Byte]) throws(Failure) {
            _ = try encode(output, into: &buffer)
        }

        public func encode(_ output: Output, into buffer: inout [Byte]) throws(Failure) -> HTTP.MediaType {
            for (boundary, mediaType) in Self.boundaries {
                do throws(IETF.RFC.`2046`.Multipart.Error) {
                    try IETF.RFC.`7578`.Form.Data.write(output.fields, files: output.files, boundary: boundary, into: &buffer)
                    return mediaType
                } catch {
                    continue
                }
            }
            throw .unprintable
        }
    }

    extension HTTP.Body.Multipart {

        static let boundaries: [(IETF.RFC.`2046`.Boundary, HTTP.MediaType)] = (0...16).compactMap { index in
            let text = index == 0 ? "form-data-boundary" : "form-data-boundary-\(index)"
            guard let boundary = IETF.RFC.`2046`.Boundary(rawValue: text) else { return nil }
            var mediaType = HTTP.MediaType.formData
            mediaType.parameters.append(HTTP.MediaType.Parameter(name: .boundary, value: text))
            return (boundary, mediaType)
        }
    }

    extension HTTP.Body {

        public static var multipart: HTTP.Body.Coded<HTTP.Body.Multipart> {
            .init(.init())
        }
    }

    extension HTTP.MediaType.Name {
        static let boundary = Self(__unchecked: (), rawValue: "boundary")
    }

    extension HTTP.Body.Multipart: Swift.Equatable {}
    extension HTTP.Body.Multipart: Swift.Hashable {}
#endif
