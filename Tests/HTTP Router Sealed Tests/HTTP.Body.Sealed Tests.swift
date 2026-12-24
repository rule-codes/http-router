#if Sealed
    import Byte
    import Coder
    import HTTP
    import HTTP_Router
    import HTTP_Router_Sealed
    import IANA_Media_Types
    import IETF_RFC_6265
    import IETF_RFC_8439
    import IETF_RFC_9110
    import Random
    import Testing

    @Suite
    struct `HTTP.Body.Sealed Tests` {

        static let key = IETF.RFC.`8439`.Key(Swift.Array(0..<32))!

        static let other = IETF.RFC.`8439`.Key(Swift.Array(repeating: 7, count: 32))!

        static func sealed(_ key: IETF.RFC.`8439`.Key = key, nonce: Swift.UInt8 = 1) -> HTTP.Body.Sealed<Text> {
            HTTP.Body.Sealed(Text(), key: key) { (span: inout MutableRawSpan) throws(Random.Error) in
                for index in 0..<span.byteCount { span.storeBytes(of: nonce, toByteOffset: index, as: Swift.UInt8.self) }
            }
        }

        @Test
        func `what is sealed opens to the same value`() throws {
            var bytes: [Byte] = []
            _ = try Self.sealed().encode("member 42", into: &bytes)
            #expect(try Self.sealed().decode(&bytes, as: Text.contentType) == "member 42")
        }

        @Test
        func `the sealed text is base64url and hides the value`() throws {
            var bytes: [Byte] = []
            _ = try Self.sealed().encode("member 42", into: &bytes)
            let text = Swift.String(decoding: bytes.map(\.bitPattern), as: UTF8.self)
            #expect(!text.contains("member"))
            #expect(text.count == 50)
            #expect(text.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" })
        }

        @Test
        func `another nonce seals to another text`() throws {
            var first: [Byte] = []
            var second: [Byte] = []
            _ = try Self.sealed(nonce: 1).encode("member 42", into: &first)
            _ = try Self.sealed(nonce: 2).encode("member 42", into: &second)
            #expect(first != second)
        }

        @Test
        func `another key cannot open it`() throws {
            var bytes: [Byte] = []
            _ = try Self.sealed().encode("member 42", into: &bytes)
            #expect {
                try Self.sealed(Self.other).decode(&bytes, as: Text.contentType)
            } throws: { error in
                guard case .forged = error as? HTTP.Body.Sealed<Text>.Error else { return false }
                return true
            }
        }

        @Test
        func `a changed text is forged`() throws {
            var bytes: [Byte] = []
            _ = try Self.sealed().encode("member 42", into: &bytes)
            let last = bytes.endIndex - 1
            bytes[last] = bytes[last] == Byte(bitPattern: Swift.UInt8(ascii: "A")) ? Byte(bitPattern: Swift.UInt8(ascii: "B")) : Byte(bitPattern: Swift.UInt8(ascii: "A"))
            #expect {
                try Self.sealed().decode(&bytes, as: Text.contentType)
            } throws: { error in
                guard case .forged = error as? HTTP.Body.Sealed<Text>.Error else { return false }
                return true
            }
        }

        @Test
        func `text that is not base64url is malformed`() throws {
            var bytes = Swift.Array("not sealed!".utf8).map(Byte.init(bitPattern:))
            #expect {
                try Self.sealed().decode(&bytes, as: Text.contentType)
            } throws: { error in
                guard case .malformed = error as? HTTP.Body.Sealed<Text>.Error else { return false }
                return true
            }
        }

        @Test
        func `a sealed cookie is written and read back`() throws {
            let cookie = HTTP.Cookie.Set(try IETF.RFC.`6265`.Cookie.Name("session"), Self.sealed(), httpOnly: true)
            var reply = HTTP.Router.Response.blank
            try cookie.serialize("member 42", into: &reply)
            #expect(try cookie.parse(&reply) == "member 42")
        }
    }

    extension `HTTP.Body.Sealed Tests` {

        struct Text: HTTP.Body.Coder.`Protocol`, Sendable {

            typealias Input = [Byte]

            typealias Output = Swift.String

            typealias Buffer = [Byte]

            typealias Failure = Never

            typealias Body = Never

            static var contentType: HTTP.MediaType { .plain }

            func parse(_ input: inout [Byte]) -> Swift.String {
                defer { input = [] }
                return Swift.String(decoding: input.map(\.bitPattern), as: UTF8.self)
            }

            func serialize(_ output: Swift.String, into buffer: inout [Byte]) {
                buffer.append(contentsOf: output.utf8.map(Byte.init(bitPattern:)))
            }
        }
    }
#endif
