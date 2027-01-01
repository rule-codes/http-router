#if Cookie
    import Byte
    public import Coder
    public import HTTP
    public import IETF_RFC_10025
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Cookie {

        public struct Field<Coder: HTTP.Body.Coder.`Protocol`>: Sendable where Coder: Sendable {

            public let name: IETF.RFC.`10025`.Cookie.Name

            public let coder: Coder

            public init(_ name: IETF.RFC.`10025`.Cookie.Name, _ coder: Coder) {
                self.name = name
                self.coder = coder
            }
        }
    }

    extension HTTP.Cookie.Field: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Coder.Output

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Coder.Output {
            let pairs = input.headers
                .filter { $0.name == .cookie }
                .flatMap { IETF.RFC.`10025`.Cookie.parse(skippingInvalidPairs: $0.value.text).pairs }
            guard let value = IETF.RFC.`10025`.Cookie(pairs: pairs).value(named: name) else {
                throw .mismatch
            }
            var bytes = value.utf8.map(Byte.init(bitPattern:))
            do throws(Coder.Failure) {
                return try coder.decode(&bytes, as: Coder.contentType)
            } catch {
                throw .malformed
            }
        }

        public func serialize(_ output: Coder.Output, into buffer: inout Buffer) throws(Failure) {
            var bytes: [Byte] = []
            do throws(Coder.Failure) {
                _ = try coder.encode(output, into: &bytes)
            } catch {
                throw .unprintable
            }
            let pair: IETF.RFC.`10025`.Cookie.Pair
            do throws(IETF.RFC.`10025`.Cookie.Pair.Error) {
                pair = try IETF.RFC.`10025`.Cookie.Pair(name: name, value: Swift.String(decoding: bytes.map { $0.bitPattern }, as: UTF8.self))
            } catch {
                throw .unprintable
            }
            let existing = buffer.headers.first { $0.name == .cookie }
            let field: IETF.RFC.`9110`.Field
            do throws(IETF.RFC.`9110`.Field.Error) {
                field = IETF.RFC.`9110`.Field(
                    name: .cookie,
                    value: try IETF.RFC.`9110`.Field.Value(existing.map { "\($0.value.text); \(pair.serialized)" } ?? pair.serialized)
                )
            } catch {
                throw .unprintable
            }
            if let existing { buffer.headers.remove(existing.name) }
            buffer.headers.append(field)
        }
    }

    extension HTTP.Cookie.Field: Swift.Equatable where Coder: Swift.Equatable {}
    extension HTTP.Cookie.Field: Swift.Hashable where Coder: Swift.Hashable {}
#endif
