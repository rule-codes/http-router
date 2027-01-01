#if Sealed
    import Byte
    import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_10025
    public import IETF_RFC_8439
    public import IETF_RFC_9110
    public import Random

    extension HTTP.Cookie {

        public struct Sealing: Sendable {

            public let name: IETF.RFC.`10025`.Cookie.Name

            public let key: IETF.RFC.`8439`.Key

            public let fill: @Sendable (inout MutableRawSpan) throws(Random.Error) -> Void

            public init(
                _ name: IETF.RFC.`10025`.Cookie.Name,
                key: IETF.RFC.`8439`.Key,
                fill: @escaping @Sendable (inout MutableRawSpan) throws(Random.Error) -> Void
            ) {
                self.name = name
                self.key = key
                self.fill = fill
            }
        }
    }

    extension HTTP.Cookie.Sealing {

        var sealed: HTTP.Body.Sealed<HTTP.Body.Octets> {
            HTTP.Body.Sealed(HTTP.Body.Octets(), key: key, fill: fill)
        }

        public func opened(_ request: HTTP.Router.Request) -> HTTP.Router.Request {
            var fields: [HTTP.Field] = []
            fields.reserveCapacity(request.headers.count)
            for field in request.headers {
                guard field.name == .cookie else {
                    fields.append(field)
                    continue
                }
                let pairs = IETF.RFC.`10025`.Cookie.parse(skippingInvalidPairs: field.value.text).pairs.compactMap { pair in
                    pair.name == name.description ? plain(pair.value).flatMap { self.pair($0) } : pair
                }
                guard !pairs.isEmpty, let value = Self.value(IETF.RFC.`10025`.Cookie(pairs: pairs).headerValue) else {
                    continue
                }
                fields.append(HTTP.Field(name: .cookie, value: value))
            }
            var request = request
            request.headers = HTTP.Message.Headers(fields)
            return request
        }

        public func sealed(_ response: HTTP.Router.Response) throws(HTTP.Router.Error) -> HTTP.Router.Response {
            var fields: [HTTP.Field] = []
            fields.reserveCapacity(response.headers.count)
            for field in response.headers {
                guard field.name == .setCookie, let cookie = Self.cookie(field.value.text), cookie.pair.name == name.description else {
                    fields.append(field)
                    continue
                }
                var bytes: [Byte] = []
                do {
                    _ = try sealed.encode(cookie.pair.value.utf8.map(Byte.init(bitPattern:)), into: &bytes)
                    let value = Swift.String(decoding: bytes.map(\.bitPattern), as: UTF8.self)
                    let pair = try IETF.RFC.`10025`.Cookie.Pair(name: name, value: value)
                    let text = pair.serialized + cookie.attributes
                    fields.append(HTTP.Field(name: .setCookie, value: try HTTP.Field.Value(text)))
                } catch {
                    throw .unprintable
                }
            }
            var response = response
            response.headers = HTTP.Message.Headers(fields)
            return response
        }

        func plain(_ value: Swift.String) -> Swift.String? {
            var bytes = value.utf8.map(Byte.init(bitPattern:))
            do throws(HTTP.Body.Sealed<HTTP.Body.Octets>.Error) {
                return Swift.String(validating: try sealed.decode(&bytes, as: HTTP.Body.Octets.contentType).map(\.bitPattern), as: UTF8.self)
            } catch {
                return nil
            }
        }

        func pair(_ value: Swift.String) -> IETF.RFC.`10025`.Cookie.Pair? {
            do {
                return try IETF.RFC.`10025`.Cookie.Pair(name: name, value: value)
            } catch {
                return nil
            }
        }

        static func cookie(_ text: Swift.String) -> (pair: IETF.RFC.`10025`.Cookie.Pair, attributes: Swift.Substring)? {
            let end = text.firstIndex(of: ";") ?? text.endIndex
            var segment = text[..<end]
            while segment.first == " " || segment.first == "\t" { segment = segment.dropFirst() }
            while segment.last == " " || segment.last == "\t" { segment = segment.dropLast() }
            do {
                return (try IETF.RFC.`10025`.Cookie.Pair(segment), text[end...])
            } catch {
                return nil
            }
        }

        static func value(_ text: Swift.String) -> HTTP.Field.Value? {
            do {
                return try HTTP.Field.Value(text)
            } catch {
                return nil
            }
        }
    }
#endif
