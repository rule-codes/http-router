import Byte
import Checkpoint
import Coder
import Either
import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IANA_Media_Types
import IETF_RFC_10025
import IETF_RFC_3986
import IETF_RFC_9110
import Interface
import Operation
import Optic
import Optic_Prism_Macro
import Parser
import Serializer

extension IETF.RFC.`10025`.Cookie.Name {

    static let accessToken = checked { try Self("access_token") }

    static let refreshToken = checked { try Self("refresh_token") }

    static let other = checked { try Self("other") }
}

func checked<Value, Failure: Swift.Error>(_ make: () throws(Failure) -> Value) -> Value {
    do throws(Failure) {
        return try make()
    } catch {
        fatalError("\(error)")
    }
}

func bytes(_ text: String) -> [Byte] {
    text.utf8.map(Byte.init(bitPattern:))
}

struct Word: LosslessStringConvertible, Hashable, Sendable {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

struct Limit: LosslessStringConvertible, Hashable, Sendable {
    let value: Int

    init(_ value: Int) {
        self.value = value
    }

    init?(_ description: String) {
        guard let value = Int(description) else { return nil }
        self.init(value)
    }

    var description: String {
        value.description
    }
}

func asking(_ target: HTTP.Target) -> HTTP.Router.Request {
    HTTP.Router.Request(method: .get, target: target)
}

func posting(_ target: String = "/", content: String? = nil) throws -> HTTP.Router.Request {
    HTTP.Router.Request(method: .post, target: try HTTP.Target(target), headers: [], content: content.map(bytes))
}

struct Rejecting: HTTP.Body.Coder.`Protocol`, Sendable {

    enum Failure: Swift.Error, Equatable { case rejected }

    typealias Input = [Byte]
    typealias Buffer = [Byte]
    typealias Output = String
    typealias Body = Never

    static var contentType: HTTP.MediaType { .plain }

    func parse(_ input: inout [Byte]) throws(Failure) -> String {
        let text = String(decoding: input.map(\.bitPattern), as: UTF8.self)
        guard text != "rejected" else { throw .rejected }
        input = []
        return text
    }

    func serialize(_ output: String, into buffer: inout [Byte]) throws(Failure) {
        guard output != "rejected" else { throw .rejected }
        buffer.append(contentsOf: bytes(output))
    }
}

struct Injecting: HTTP.Body.Coder.`Protocol`, Sendable {

    typealias Input = [Byte]
    typealias Buffer = [Byte]
    typealias Output = String
    typealias Failure = Never
    typealias Body = Never

    static let contentType = HTTP.MediaType(type: .init(__unchecked: (), rawValue: "text"), subtype: .init(__unchecked: (), rawValue: "a\r\nb"))

    func parse(_ input: inout [Byte]) -> String { "" }

    func serialize(_ output: String, into buffer: inout [Byte]) {}
}

enum Refusal: Swift.Error, Equatable {

    case refused

    struct Coder: Coding {
        var body:
            some Coding
                & Parsing<ArraySlice<Byte>, Refusal, Swift.String.Coder.Error>
                & Serializing<Refusal, [Byte], Swift.String.Coder.Error>
        {
            return Swift.String.Coder().map(
                to: { _ in Refusal.refused },
                from: { _ in "refused" }
            )
        }
    }
}

#if Interface
    @Interface
    struct Fixture: Fixture.Interface {
        protocol Interface {
            func echo(_ word: Word) async -> Word
            func shout(_ word: Word) async throws(Refusal) -> Word
        }
    }

    extension Fixture.Echo: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["echo"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Fixture.Shout: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["shout"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Fixture: HTTP.Routable {}

    @Interface
    struct Single: Single.Interface {
        protocol Interface {
            func respond(_ limit: Limit) async throws(Refusal) -> Word
        }
    }

    extension Single.Respond: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["respond"], query: nil)
            HTTP.Content<HTTP.Router.Request, Swift.String.Coder.Lossless<Limit>>(Swift.String.Coder.Lossless<Limit>())
        }
    }

    extension Single: HTTP.Routable {}

    @Interface
    struct Committed: Committed.Interface {
        protocol Interface {
            func count(_ limit: Limit) async -> Limit
            func name(_ word: Word) async -> Word
        }
    }

    extension Committed.Count: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["same"], query: nil)
            HTTP.Content<HTTP.Router.Request, Swift.String.Coder.Lossless<Limit>>(Swift.String.Coder.Lossless<Limit>())
        }
    }

    extension Committed.Name: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["same"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Committed: HTTP.Routable {}

    @Interface
    struct Owned: Owned.Interface {
        struct Token: ~Copyable {
            let value: Int
        }

        protocol Interface {
            func consume(_ token: consuming Token) async -> Int
        }
    }

    extension Owned.Token {

        struct Coder: Coding {

            typealias Input = ArraySlice<Byte>

            typealias Output = Owned.Consume.Input

            typealias Buffer = [Byte]

            typealias Failure = HTTP.Router.Error

            func parse(_ input: inout ArraySlice<Byte>) throws(HTTP.Router.Error) -> Owned.Consume.Input {
                do throws(Swift.String.Coder.Error) {
                    return .init(Owned.Token(value: try Swift.String.Coder.Lossless<Int>().parse(&input)))
                } catch {
                    throw .malformed
                }
            }

            func serialize(_ output: borrowing Owned.Consume.Input, into buffer: inout [Byte]) throws(HTTP.Router.Error) {
                do throws(Swift.String.Coder.Error) {
                    try Swift.String.Coder.Lossless<Int>().serialize(output.token.value, into: &buffer)
                } catch {
                    throw .unprintable
                }
            }
        }

    }

    extension Owned: HTTP.Routable {

        static var router: some HTTP.Router.`Protocol`<Call> {
            Optic.Case.Coder(Call.cases.consume.prism, Call.cases.consume.fold, absent: .mismatch) {
                .post
                HTTP.Target.origin(path: ["consume"], query: nil)
                HTTP.Content<HTTP.Router.Request, Owned.Token.Coder>(Owned.Token.Coder())
            }
        }
    }

    @Interface
    struct Linear: Linear.Interface {
        protocol Interface {

            var owned: Owned { get }
            var single: Single { get }
        }
    }

    extension Linear: HTTP.Routable {

        static var router: some HTTP.Router.`Protocol`<Call> {
            Optic.Case.Coder(Call.cases.owned, absent: .mismatch) {
                Owned.router
            }
            Optic.Case.Coder(Call.cases.single, absent: .mismatch) {
                Single.router
            }
        }
    }

    @Interface
    struct Leaf: Leaf.Interface {
        protocol Interface {
            func op(_ word: Word) async -> Word
        }
    }

    extension Leaf.Op: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .put
            HTTP.Target.origin(path: ["leaf"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Leaf: HTTP.Routable {}

    @Interface
    struct Middle: Middle.Interface {
        protocol Interface {

            var leaf: Leaf { get }
        }
    }

    extension Middle: HTTP.Routable {}

    @Interface
    struct Root: Root.Interface {
        protocol Interface {

            var middle: Middle { get }

            func ping() async
        }
    }

    extension Root.Ping: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.origin(path: ["ping"], query: nil)
        }
    }

    extension Root: HTTP.Routable {}

    @Interface
    struct Wide: Wide.Interface {
        protocol Interface {
            func c1(_ word: Word) async -> Word
            func c2(_ word: Word) async -> Word
            func c3(_ word: Word) async -> Word
            func c4(_ word: Word) async -> Word
            func c5(_ word: Word) async -> Word
            func c6(_ word: Word) async -> Word
            func c7(_ word: Word) async -> Word
            func c8(_ word: Word) async -> Word
            func c9(_ word: Word) async -> Word
            func c10(_ word: Word) async -> Word
            func c11(_ word: Word) async -> Word
            func c12(_ word: Word) async -> Word
            func c13(_ word: Word) async -> Word
            func c14(_ word: Word) async -> Word
            func c15(_ word: Word) async -> Word
            func c16(_ word: Word) async -> Word
        }
    }

    extension Wide.C1: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c1"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C2: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c2"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C3: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c3"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C4: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c4"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C5: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c5"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C6: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c6"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C7: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c7"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C8: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c8"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C9: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c9"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C10: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c10"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C11: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c11"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C12: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c12"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C13: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c13"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C14: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c14"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C15: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c15"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide.C16: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Target.origin(path: ["c16"], query: nil)
            HTTP.Content(Swift.String.Coder.Lossless<Word>())
        }
    }

    extension Wide: HTTP.Routable {}

    @Prisms
    enum Site {
        case home
        case api(Fixture.Call)
    }

    extension Site: HTTP.Routable {

        static var router: some HTTP.Router.`Protocol`<Self> {
            Optic.Case.Coder(prisms.home) {
                .get
                HTTP.Target.origin(path: [], query: nil)
            }
            Optic.Case.Coder(prisms.api) {
                Fixture.router
            }
        }
    }
#endif
