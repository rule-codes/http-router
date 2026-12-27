#if Sealed
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_8439
    public import IETF_RFC_9110
    import IETF_RFC_4648
    public import Random

    extension HTTP.Body {

        public struct Sealed<Inner: HTTP.Body.Coder.`Protocol`>: Sendable where Inner: Sendable {

            public let inner: Inner

            public let key: IETF.RFC.`8439`.Key

            public let fill: @Sendable (inout MutableRawSpan) throws(Random.Error) -> Void

            public init(
                _ inner: Inner,
                key: IETF.RFC.`8439`.Key,
                fill: @escaping @Sendable (inout MutableRawSpan) throws(Random.Error) -> Void
            ) {
                self.inner = inner
                self.key = key
                self.fill = fill
            }
        }
    }

    extension HTTP.Body.Sealed: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Inner.Output

        public typealias Buffer = [Byte]

        public typealias Failure = HTTP.Body.Sealed<Inner>.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { Inner.contentType }

        private static var drawn: Swift.Int { Swift.max(0, IETF.RFC.`8439`.Nonce.length) }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Inner.Output {
            let text = Swift.String(decoding: input.map(\.bitPattern), as: UTF8.self)
            guard
                let whole = text.base64URL.decoded(),
                whole.count > Self.drawn,
                let nonce = IETF.RFC.`8439`.Nonce(whole.prefix(Self.drawn).map(\.bitPattern))
            else {
                throw .malformed
            }
            var opened: [Byte]
            do throws(IETF.RFC.`8439`.AEAD.Error) {
                opened = try IETF.RFC.`8439`.AEAD.opened(whole.dropFirst(Self.drawn).map(\.bitPattern), key: key, nonce: nonce)
                    .map(Byte.init(bitPattern:))
            } catch {
                throw .forged
            }
            input = []
            do throws(Inner.Failure) {
                return try inner.decode(&opened, as: Inner.contentType)
            } catch {
                throw .inner(error)
            }
        }

        public func serialize(_ output: Inner.Output, into buffer: inout [Byte]) throws(Failure) {
            var plain: [Byte] = []
            do throws(Inner.Failure) {
                _ = try inner.encode(output, into: &plain)
            } catch {
                throw .inner(error)
            }
            var drawn = [Swift.UInt8](repeating: 0, count: Self.drawn)
            do throws(Random.Error) {
                var span = drawn.mutableSpan
                var bytes = span.mutableBytes
                try fill(&bytes)
            } catch {
                throw .random(error)
            }
            guard let nonce = IETF.RFC.`8439`.Nonce(drawn) else {
                throw .random(.entropyNotReady)
            }
            var whole = drawn.map(Byte.init(bitPattern:))
            whole.append(contentsOf: IETF.RFC.`8439`.AEAD.sealed(plain.map(\.bitPattern), key: key, nonce: nonce).map(Byte.init(bitPattern:)))
            buffer.append(contentsOf: whole.base64URL.encoded(padding: .omitted).utf8.map(Byte.init(bitPattern:)))
        }
    }
#endif
