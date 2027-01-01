#if Cookie
    import Byte
    public import Coder
    public import HTTP
    public import IETF_RFC_3986
    public import IETF_RFC_10025
    public import IETF_RFC_9110
    import Parser
    import Serializer
    public import Time

    extension HTTP.Cookie {

        public struct Set<Coder: HTTP.Body.Coder.`Protocol`>: Sendable where Coder: Sendable {

            public let name: IETF.RFC.`10025`.Cookie.Name

            public let coder: Coder

            public let path: IETF.RFC.`3986`.URI.Path?

            public let expires: Time.Instant?

            public let maxAge: Duration?

            public let secure: Bool

            // swift-linter:disable:next compound identifier
            // REASON: the attribute has the name RFC 10025, section 4.1.2.6, gives it, HttpOnly, as `IETF.RFC.`10025`.Set.Cookie.httpOnly` has it.
            public let httpOnly: Bool

            public let sameSite: IETF.RFC.`10025`.Set.Cookie.SameSite?

            public let extensions: [Swift.String]

            public init(
                _ name: IETF.RFC.`10025`.Cookie.Name,
                _ coder: Coder,
                path: IETF.RFC.`3986`.URI.Path? = nil,
                expires: Time.Instant? = nil,
                maxAge: Duration? = nil,
                secure: Bool = false,
                httpOnly: Bool = false,
                sameSite: IETF.RFC.`10025`.Set.Cookie.SameSite? = nil,
                extensions: [Swift.String] = []
            ) {
                self.name = name
                self.coder = coder
                self.path = path
                self.expires = expires
                self.maxAge = maxAge
                self.secure = secure
                self.httpOnly = httpOnly
                self.sameSite = sameSite
                self.extensions = extensions
            }
        }
    }

    extension HTTP.Cookie.Set: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Coder.Output

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Coder.Output {
            var found: (offset: Swift.Int, value: Swift.String)?
            for (offset, field) in input.headers.enumerated() where field.name == .setCookie {
                let cookie: IETF.RFC.`10025`.Set.Cookie.Received
                do throws(IETF.RFC.`10025`.Set.Cookie.Received.Error) {
                    cookie = try IETF.RFC.`10025`.Set.Cookie.Received(field.value.text)
                } catch {
                    continue
                }
                if cookie.name == name.description {
                    found = (offset, cookie.value)
                    break
                }
            }
            guard let found else {
                throw .mismatch
            }
            var bytes = found.value.utf8.map(Byte.init(bitPattern:))
            let output: Coder.Output
            do throws(Coder.Failure) {
                output = try coder.decode(&bytes, as: Coder.contentType)
            } catch {
                throw .malformed
            }
            var rest: [HTTP.Field] = []
            rest.reserveCapacity(input.headers.count)
            for (offset, field) in input.headers.enumerated() where offset != found.offset { rest.append(field) }
            input.headers = HTTP.Message.Headers(rest)
            return output
        }

        public func serialize(_ output: Coder.Output, into buffer: inout Buffer) throws(Failure) {
            var bytes: [Byte] = []
            do throws(Coder.Failure) {
                _ = try coder.encode(output, into: &bytes)
            } catch {
                throw .unprintable
            }
            if let maxAge {
                guard maxAge >= .seconds(Swift.Int64.min), maxAge <= .seconds(Swift.Int64.max) else { throw .unprintable }
            }
            let field: HTTP.Field
            do {
                let cookie = try IETF.RFC.`10025`.Set.Cookie(
                    pair: try IETF.RFC.`10025`.Cookie.Pair(name: name, value: Swift.String(decoding: bytes.map { $0.bitPattern }, as: UTF8.self)),
                    expires: expires,
                    maxAge: maxAge,
                    path: path,
                    secure: secure,
                    httpOnly: httpOnly,
                    sameSite: sameSite,
                    extensions: extensions
                )
                field = HTTP.Field(name: .setCookie, value: try HTTP.Field.Value(cookie.headerValue))
            } catch {
                throw .unprintable
            }
            buffer.headers.append(field)
        }
    }

    extension HTTP.Cookie.Set: Swift.Equatable where Coder: Swift.Equatable {}
    extension HTTP.Cookie.Set: Swift.Hashable where Coder: Swift.Hashable {}
#endif
