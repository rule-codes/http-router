#if Cookie
    import Byte
    public import Coder
    public import HTTP
    public import IETF_RFC_3986
    public import IETF_RFC_6265
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Cookie {

        public struct Set<Coder: HTTP.Body.Coder.`Protocol`>: Sendable where Coder: Sendable {

            public let name: IETF.RFC.`6265`.Cookie.Name

            public let coder: Coder

            public let path: IETF.RFC.`3986`.URI.Path?

            public let maxAge: Duration?

            public let secure: Bool

            // swift-linter:disable:next compound identifier
            // REASON: the attribute has the name RFC 6265, section 4.1.2.6, gives it, HttpOnly, as `IETF.RFC.`6265`.Set.Cookie.httpOnly` has it.
            public let httpOnly: Bool

            public let extensions: [Swift.String]

            public init(
                _ name: IETF.RFC.`6265`.Cookie.Name,
                _ coder: Coder,
                path: IETF.RFC.`3986`.URI.Path? = nil,
                maxAge: Duration? = nil,
                secure: Bool = false,
                httpOnly: Bool = false,
                extensions: [Swift.String] = []
            ) {
                self.name = name
                self.coder = coder
                self.path = path
                self.maxAge = maxAge
                self.secure = secure
                self.httpOnly = httpOnly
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
                let cookie: IETF.RFC.`6265`.Set.Cookie
                do throws(IETF.RFC.`6265`.Set.Cookie.Error) {
                    cookie = try IETF.RFC.`6265`.Set.Cookie(field.value.text)
                } catch {
                    continue
                }
                if name.matches(cookie.pair) {
                    found = (offset, cookie.pair.value)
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
            var seconds: Swift.Int64?
            if let maxAge {
                guard maxAge >= .seconds(Swift.Int64.min), maxAge <= .seconds(Swift.Int64.max) else { throw .unprintable }
                seconds = maxAge.components.seconds
            }
            let field: HTTP.Field
            do {
                let cookie = try IETF.RFC.`6265`.Set.Cookie(
                    pair: try IETF.RFC.`6265`.Cookie.Pair(name: name, value: Swift.String(decoding: bytes.map { $0.bitPattern }, as: UTF8.self)),
                    maxAge: seconds,
                    path: path,
                    secure: secure,
                    httpOnly: httpOnly,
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
