#if Interface && JSON && Form
    import Byte
    import Coder
    import Either
    import Form
    import Form_Macros
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import JSON
    import JSON_Macros
    import Parser
    import Serializer

    func checked<Value, Failure: Swift.Error>(_ make: () throws(Failure) -> Value) -> Value {
        do throws(Failure) {
            return try make()
        } catch {
            fatalError("\(error)")
        }
    }

    extension HTTP.Field.Name {

        static let idempotencyKey = checked { try HTTP.Field.Name("Idempotency-Key") }

        static let receiptNumber = checked { try HTTP.Field.Name("Receipt-Number") }
    }

    func bytes(_ text: String) -> [Byte] {
        text.utf8.map(Byte.init(bitPattern:))
    }

    func text(_ bytes: [Byte]?) -> String {
        String(decoding: (bytes ?? []).map(\.bitPattern), as: UTF8.self)
    }

    enum Shop {

        struct ID: LosslessStringConvertible, ExpressibleByStringLiteral, Hashable, Sendable {
            let description: String

            init(stringLiteral value: String) {
                self.description = value
            }

            init(_ description: String) {
                self.description = description
            }
        }

        struct Key: LosslessStringConvertible, ExpressibleByStringLiteral, Hashable, Sendable {
            let description: String

            init(stringLiteral value: String) {
                self.description = value
            }

            init(_ description: String) {
                self.description = description
            }
        }

        @Coded(keys: .snake, nulls: .omitted)
        struct Order: Hashable, Sendable {
            var id: String
            var item: String
            var count: Int
            var giftNote: String?
        }

        @Coded
        struct Listing: Hashable, Sendable {
            var orders: [Order]
        }

        @Form(keys: .snake)
        struct Draft: Hashable, Sendable {
            var item: String
            var count: Int
            var giftNote: String?
        }

        @Form(keys: .snake)
        struct Note: Hashable, Sendable {
            var giftNote: String
        }

        enum Size: String, Hashable, Sendable, Form.Coded {
            case small
            case large
        }

        @Form
        struct Box: Hashable, Sendable {
            var size: Size
        }

        @Form
        struct Page: Hashable, Sendable {
            var limit: Int?
            var after: String?
        }

        struct Receipt: Hashable, Sendable {
            var number: String
        }

        enum Failure: Swift.Error, Hashable, Sendable {
            case refused(Int, String)
            case offline
            case garbled(HTTP.Router.Error)
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Orders: Orders.Interface, Sendable {
            protocol Interface {
                func create(_ draft: Shop.Draft, key: Shop.Key?) async throws(Shop.Failure) -> Shop.Order
                func list(_ page: Shop.Page) async throws(Shop.Failure) -> Shop.Listing
                func retrieve(id: Shop.ID, expand: [String]) async throws(Shop.Failure) -> Shop.Order
                func amend(id: Shop.ID, _ order: Shop.Order) async throws(Shop.Failure) -> Shop.Order
                func cancel(id: Shop.ID) async throws(Shop.Failure)
                func receipt(id: Shop.ID) async throws(Shop.Failure) -> Shop.Receipt
                func watch(id: Shop.ID) async throws(Shop.Failure) -> AsyncThrowingStream<String, any Swift.Error>
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Uploads: Uploads.Interface, Sendable {
            protocol Interface {
                func put(to address: IETF.RFC.`3986`.URI, _ label: String) async throws(Shop.Failure)
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Desk: Desk.Interface, Sendable {
            protocol Interface {
                func revise(id: Shop.ID, _ note: Shop.Note) async throws(Shop.Failure) -> Shop.Order
                func open(_ draft: Shop.Draft) async throws(Shop.Failure) -> Shop.Order
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Ledger: Ledger.Interface, Sendable {
            protocol Interface {
                func line(account: Shop.ID, number: Int) -> String
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Probe: Probe.Interface, Sendable {
            protocol Interface {
                func read(id: Shop.ID) -> String
                func size(id: Shop.ID) -> String
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Archive: Archive.Interface, Sendable {
            protocol Interface {
                func file(path: IETF.RFC.`3986`.URI.Path) -> String
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Office: Office.Interface, Sendable {
            protocol Interface {
                var orders: Shop.Orders { get }
                var desk: Shop.Desk { get }
            }
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                var orders: Shop.Orders { get }
                func ping() async throws(Shop.Failure)
            }
        }
    }

    extension Shop.Failure: HTTP.Failure {

        struct Refusal: Coding {

            typealias Input = HTTP.Router.Response

            typealias Output = Shop.Failure

            typealias Buffer = HTTP.Router.Response

            typealias Failure = HTTP.Router.Error

            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Shop.Failure {
                guard input.status.isClientError || input.status.isServerError else {
                    throw .mismatch
                }
                let message = text(input.content)
                input.content = nil
                return .refused(input.status.code, message)
            }

            func serialize(_ output: Shop.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                guard case .refused(let code, let message) = output else {
                    throw .unprintable
                }
                buffer.status = HTTP.Status(code)
                buffer.content = bytes(message)
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { .offline }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .garbled(error) }
    }

    extension Shop.Receipt: HTTP.Reply.Coded {

        struct Reply: Coding {

            typealias Input = HTTP.Router.Response

            typealias Output = Shop.Receipt

            typealias Buffer = HTTP.Router.Response

            typealias Failure = HTTP.Router.Error

            typealias Body = Never

            static var name: HTTP.Field.Name { .receiptNumber }

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Shop.Receipt {
                guard let number = input.headers[Self.name].first else {
                    throw .malformed
                }
                return .init(number: number.text)
            }

            func serialize(_ output: Shop.Receipt, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                buffer.status = .ok
                buffer.headers.append(HTTP.Field(name: Self.name, value: .init(unchecked: output.number)))
            }
        }

        static var reply: Reply { Reply() }
    }

    extension Shop.Orders.Create: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("orders")
            HTTP.Body.form(Shop.Draft.self)
            HTTP.Header.Field<HTTP.Router.Request, Shop.Key>.Optional(.idempotencyKey)
        }
    }

    extension Shop.Orders.List: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("orders")
            HTTP.Query.form(Shop.Page.self)
        }
    }

    extension Shop.Orders.Retrieve: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("orders")
            HTTP.Segment.Value<Shop.ID>()
            HTTP.Query.Form("expand", Form.Array(String.fields))
        }
    }

    extension Shop.Orders.Amend: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .put
            HTTP.Segment("orders")
            HTTP.Segment.Value<Shop.ID>()
            HTTP.Body.json(Shop.Order.self)
        }
    }

    extension Shop.Orders.Cancel: HTTP.Acknowledged {
        static var route: HTTP.Route<Input> {
            .delete
            HTTP.Segment("orders")
            HTTP.Segment.Value<Shop.ID>()
        }
    }

    extension Shop.Orders.Receipt: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("orders")
            HTTP.Segment.Value<Shop.ID>()
            HTTP.Segment("receipt")
        }
    }

    extension Shop.Orders.Watch: HTTP.Streamed {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("orders")
            HTTP.Segment.Value<Shop.ID>()
            HTTP.Segment("events")
        }

        static func output<Chunks: AsyncSequence & Sendable>(
            reading response: HTTP.Message.Response<Chunks>
        ) throws(Shop.Failure) -> AsyncThrowingStream<String, any Swift.Error> where Chunks.Element == [Byte] {
            guard response.status == .ok, let chunks = response.content else {
                throw .refused(response.status.code, "")
            }
            return AsyncThrowingStream { continuation in
                let task = Task {
                    do {
                        for try await chunk in chunks {
                            for line in text(chunk).split(separator: "\n") {
                                continuation.yield(String(line))
                            }
                        }
                        continuation.finish()
                    } catch {
                        continuation.finish(throwing: error)
                    }
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }

        static func response(
            writing output: AsyncThrowingStream<String, any Swift.Error>
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
            var content: [Byte] = []
            do {
                for try await line in output {
                    content += bytes(line + "\n")
                }
            } catch {
                throw .unprintable
            }
            return .init(status: .ok, content: content)
        }
    }

    extension Shop.Uploads.Put: HTTP.Acknowledged {
        static var route: HTTP.Route<Input> {
            .put
            HTTP.Target.Value()
            HTTP.Content<HTTP.Router.Request, Swift.String.Coder>(Swift.String.Coder())
        }
    }

    extension Shop.Desk.Open: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            "desk"
            HTTP.Body.form(Shop.Draft.self)
        }
    }

    extension Shop.Desk.Revise: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            "desk"
            \.id
            HTTP.Body.form(Shop.Note.self)
        }
    }

    extension Shop.Desk: HTTP.Interface {}

    extension Shop.Ledger.Line: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            "v1/ledger/accounts"
            \.account
            "lines"
            \.number
        }
    }

    extension Shop.Probe.Read: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            "probe"
            \.id
        }
    }

    extension Shop.Probe.Size: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .head
            "probe"
            \.id
        }
    }

    extension Shop.Archive.File: HTTP.Routed {
        static var route: HTTP.Route<Input> {
            .get
            "archive"
            \.path
        }
    }

    extension Shop.API.Ping: HTTP.Acknowledged {
        static var route: HTTP.Route<Input> {
            .get
            HTTP.Segment("ping")
        }
    }

    extension Shop.Orders: HTTP.Interface {}

    extension Shop.Uploads: HTTP.Interface {}

    extension Shop.API: HTTP.Interface {}

    extension Shop.Office: HTTP.Interface {}

    extension Shop.Office {

        static func holding(_ orders: [Shop.Order]) -> Self {
            Self(
                orders: .holding(orders),
                desk: Shop.Desk(
                    revise: { input in Shop.Order(id: input.id.description, item: "pen", count: 1, giftNote: input.note.giftNote) },
                    open: { input in
                        Shop.Order(id: "d1", item: input.draft.item, count: input.draft.count, giftNote: input.draft.giftNote)
                    }
                )
            )
        }
    }

    extension Shop.Orders {

        static func holding(_ orders: [Shop.Order]) -> Self {
            Self(
                create: { input throws(Shop.Failure) in
                    guard input.draft.count > 0 else { throw .refused(422, "count") }
                    return Shop.Order(
                        id: input.key?.description ?? "o\(orders.count + 1)",
                        item: input.draft.item,
                        count: input.draft.count,
                        giftNote: input.draft.giftNote
                    )
                },
                list: { input in
                    Shop.Listing(orders: Array(orders.prefix(input.page.limit ?? orders.count)))
                },
                retrieve: { input throws(Shop.Failure) in
                    guard let order = orders.first(where: { $0.id == input.id.description }) else {
                        throw .refused(404, "no order \(input.id)")
                    }
                    return order
                },
                amend: { input throws(Shop.Failure) in
                    guard orders.contains(where: { $0.id == input.id.description }) else {
                        throw .refused(404, "no order \(input.id)")
                    }
                    return input.order
                },
                cancel: { input throws(Shop.Failure) in
                    guard orders.contains(where: { $0.id == input.id.description }) else {
                        throw .refused(404, "no order \(input.id)")
                    }
                },
                receipt: { input in
                    Shop.Receipt(number: "r-\(input.id)")
                },
                watch: { input in
                    AsyncThrowingStream { continuation in
                        continuation.yield("placed \(input.id)")
                        continuation.yield("shipped \(input.id)")
                        continuation.finish()
                    }
                }
            )
        }
    }

    extension Shop.API {

        static func holding(_ orders: [Shop.Order]) -> Self {
            Self(ping: { _ in }, orders: .holding(orders))
        }
    }
    extension Shop {

        @Form
        struct Signup: Hashable, Sendable {
            var email: String
        }

        struct Member: Hashable, Sendable {
            var email: String
        }

        enum Screen: Hashable, Sendable {
            case welcome(String)
            case signup(retry: String)
        }

        struct Screens: Coding {

            typealias Input = HTTP.Router.Request

            typealias Output = Shop.Screen

            typealias Buffer = HTTP.Router.Request

            typealias Failure = HTTP.Router.Error

            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Shop.Screen {
                let start = input
                do throws(HTTP.Router.Error) {
                    try HTTP.Segment("welcome").parse(&input)
                    return .welcome(try HTTP.Segment.Value<String>().parse(&input))
                } catch {
                    guard error == .mismatch else { throw error }
                    input = start
                }
                try HTTP.Segment("signup").parse(&input)
                return .signup(retry: try HTTP.Segment.Value<String>().parse(&input))
            }

            func serialize(_ output: Shop.Screen, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
                switch output {
                case .welcome(let email):
                    try HTTP.Segment("welcome").serialize((), into: &buffer)
                    try HTTP.Segment.Value<String>().serialize(email, into: &buffer)

                case .signup(let field):
                    try HTTP.Segment("signup").serialize((), into: &buffer)
                    try HTTP.Segment.Value<String>().serialize(field, into: &buffer)
                }
            }
        }

        enum Rejected: Swift.Error, Hashable, Sendable {
            case retry(String)
            case offline
            case garbled(HTTP.Router.Error)
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct Membership: Membership.Interface, Sendable {
            protocol Interface {
                func join(_ signup: Shop.Signup) async throws(Shop.Rejected) -> Shop.Member
            }
        }
    }

    extension Shop.Rejected: HTTP.Failure {

        static var refusal:
            some Coding
                & Parsing<HTTP.Router.Response, Shop.Rejected, HTTP.Router.Error>
                & Serializing<Shop.Rejected, HTTP.Router.Response, HTTP.Router.Error>
        {
            HTTP.Reply.Redirect(to: Shop.Screens()).map(
                to: { (page: Shop.Screen) throws(HTTP.Router.Error) -> Shop.Rejected in
                    guard case .signup(let field) = page else { throw .mismatch }
                    return .retry(field)
                },
                from: { (rejected: Shop.Rejected) throws(HTTP.Router.Error) -> Shop.Screen in
                    guard case .retry(let field) = rejected else { throw .unprintable }
                    return .signup(retry: field)
                }
            )
        }

        static func unreachable(_ error: any Swift.Error) -> Self { .offline }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .garbled(error) }
    }

    extension Shop.Membership.Join: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            "join"
            HTTP.Body.form(Shop.Signup.self)
        }

        static var reply:
            some Coding
                & Parsing<HTTP.Router.Response, Either<Shop.Rejected, Shop.Member>, HTTP.Router.Error>
                & Serializing<Either<Shop.Rejected, Shop.Member>, HTTP.Router.Response, HTTP.Router.Error>
        {
            HTTP.Reply.Answer(
                HTTP.Reply.Redirect(to: Shop.Screens()).map(
                    to: { (page: Shop.Screen) throws(HTTP.Router.Error) -> Shop.Member in
                        guard case .welcome(let email) = page else { throw .mismatch }
                        return Shop.Member(email: email)
                    },
                    from: { (member: Shop.Member) throws(HTTP.Router.Error) -> Shop.Screen in .welcome(member.email) }
                ),
                or: Shop.Rejected.refusal
            )
        }
    }

    extension Shop.Membership: HTTP.Interface {}

    extension Shop.Membership {

        static var joining: Self {
            Self(join: { input throws(Shop.Rejected) in
                guard input.signup.email.contains("@") else { throw .retry("email") }
                return Shop.Member(email: input.signup.email)
            })
        }
    }
#endif
