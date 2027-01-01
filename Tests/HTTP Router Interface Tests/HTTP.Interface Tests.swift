#if Interface && JSON && Form
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import HTTP_Router_JSON
    import HTTP_Router_Reply
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import Interface_Test_Support
    import JSON
    import Parser
    import Serializer
    import Standard_Library_Extensions_Test_Support
    import Testing

    private let pen = Shop.Order(id: "o1", item: "pen", count: 2, giftNote: nil)

    private let ink = Shop.Order(id: "o2", item: "ink", count: 1, giftNote: "for you")

    private struct Down: Swift.Error {}

    private func served(_ shop: Shop.API) -> Shop.API {
        Shop.API(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
            await HTTP.answer(request, with: shop)
        })
    }

    private func reply<Output: JSON.Coded>(
        _: Output.Type
    ) -> some Coding & Parsing<HTTP.Router.Response, Either<Shop.Failure, Output>, HTTP.Router.Error>
        & Serializing<Either<Shop.Failure, Output>, HTTP.Router.Response, HTTP.Router.Error>
    {
        HTTP.reply {
            HTTP.Reply.Refusal(Shop.Failure.refusal)
            HTTP.Reply.Success(HTTP.Reply.Status(.ok, HTTP.Reply.JSON(Output.coder)))
        }
    }

    enum Locker {

        struct Problem: Swift.Error, Hashable, Sendable {
            var status: HTTP.Status
            var detail: String
        }

        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                func enter() async throws(Locker.Problem) -> Shop.Receipt
            }
        }
    }

    extension Locker.Problem: HTTP.Failure {

        struct Refusal: Coding {

            typealias Input = HTTP.Router.Response

            typealias Output = Locker.Problem

            typealias Buffer = HTTP.Router.Response

            typealias Failure = HTTP.Router.Error

            typealias Body = Never

            func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Locker.Problem {
                let detail = text(input.content)
                input.content = nil
                return .init(status: input.status, detail: detail)
            }

            func serialize(_ output: Locker.Problem, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
                buffer.status = output.status
                buffer.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/problem+json")))
                buffer.content = bytes(output.detail)
            }
        }

        static var refusal: Refusal { Refusal() }

        static func unreachable(_ error: any Swift.Error) -> Self { .init(status: .serviceUnavailable, detail: "unreachable") }

        static func unreadable(_ error: HTTP.Router.Error) -> Self { .init(status: .badGateway, detail: "unreadable") }
    }

    extension Locker.API.Enter: HTTP.Operation {
        static var route: HTTP.Route<Input> {
            .post
            Maze.Door(name: "enter")
        }
    }

    extension Locker.API: HTTP.Interface {

        static func failure(answering error: HTTP.Router.Error) -> (any HTTP.Failure)? {
            switch error {
            case .mismatch: Locker.Problem(status: .notFound, detail: "no route")
            case .refused(let refusal): Locker.Problem(status: .badRequest, detail: refusal.description)
            case .malformed: Locker.Problem(status: .badRequest, detail: "malformed")
            case .unprintable: nil
            }
        }
    }

    @Suite
    struct `HTTP.Route Tests` {

        @Test
        func `the parts of a route in parameter order are the operation's input`() throws {
            let input = Shop.Orders.Retrieve.Input(id: "o1", expand: ["items", "buyer"])
            let request = try Shop.Orders.Retrieve.route.request(for: input)

            #expect(request.method == .get)
            #expect(request.target.reference == "/orders/o1?expand%5B0%5D=items&expand%5B1%5D=buyer")
            #expect(try Shop.Orders.Retrieve.route.call(for: request) == input)
        }

        @Test
        func `of two operations on one path and method the one with the longer path is declared first`() throws {
            let revise = Shop.Desk.Call.revise(id: "o1", Shop.Note(giftNote: "for you"))
            let open = Shop.Desk.Call.open(Shop.Draft(item: "pen", count: 2, giftNote: nil))

            #expect(try Shop.Desk.router.request(for: revise).target.reference == "/desk/o1")
            #expect(try Shop.Desk.router.call(for: Shop.Desk.router.request(for: revise)) == revise)
            #expect(try Shop.Desk.router.call(for: Shop.Desk.router.request(for: open)) == open)
        }

        @Test
        func `a body that does not fit a shorter path leaves the request to the longer one`() throws {
            let revise = Shop.Desk.Call.revise(id: "o1", Shop.Note(giftNote: "for you"))
            let request = try Shop.Desk.router.request(for: revise)

            #expect(throws: HTTP.Router.Error.mismatch) { try Shop.Desk.Open.route.call(for: request) }
        }

        @Test
        func `a string is a fixed path and a key path is the segment of that parameter`() throws {
            let input = Shop.Ledger.Line.Input(account: "a1", number: 7)
            let request = try Shop.Ledger.Line.route.request(for: input)

            #expect(request.method == .get)
            #expect(request.target.reference == "/v1/ledger/accounts/a1/lines/7")
            #expect(try Shop.Ledger.Line.route.call(for: request) == input)
        }

        @Test
        func `a key path to a path is the rest of the path, as written`() throws {
            let input = Shop.Archive.File.Input(path: try IETF.RFC.`3986`.URI.Path("/2024/a%20b/"))
            let request = try Shop.Archive.File.route.request(for: input)

            #expect(request.target.reference == "/archive/2024/a%20b/")
            #expect(try Shop.Archive.File.route.call(for: request) == input)
            #expect(try Shop.Archive.File.route.call(for: .init(method: .get, target: .init(unchecked: "/archive"))).path.isEmpty)
        }

        @Test
        func `a HEAD request reads as the HEAD operation although a GET operation of the same path is declared first`() throws {
            var head = HTTP.Router.Request(method: .head, target: .init(unchecked: "/probe/a1"))
            var get = HTTP.Router.Request(method: .get, target: .init(unchecked: "/probe/a1"))

            #expect(try HTTP.Router.Calls<Shop.Probe>().parse(&head) == .size(id: "a1"))
            #expect(try HTTP.Router.Calls<Shop.Probe>().parse(&get) == .read(id: "a1"))
        }

        @Test
        func `a HEAD request reads as the GET operation when no HEAD operation of the path exists`() throws {
            var head = HTTP.Router.Request(method: .head, target: .init(unchecked: "/v1/ledger/accounts/a1/lines/7"))

            #expect(try HTTP.Router.Calls<Shop.Ledger>().parse(&head) == .line(account: "a1", number: 7))
        }

        @Test
        func `a fixed path that differs in a later segment does not match`() {
            let request = HTTP.Router.Request(method: .get, target: .init(unchecked: "/v1/ledger/books/a1/lines/7"))

            #expect(throws: HTTP.Router.Error.mismatch) { try Shop.Ledger.Line.route.call(for: request) }
        }

        @Test
        func `a form body and a header are parts`() throws {
            let draft = Shop.Draft(item: "pen", count: 2, giftNote: "for you")
            let request = try Shop.Orders.Create.route.request(for: .init(draft, key: "k1"))

            #expect(request.method == .post)
            #expect(request.target.reference == "/orders")
            #expect(text(request.content) == "item=pen&count=2&gift_note=for+you")
            #expect(request.headers[.contentType].first?.text == "application/x-www-form-urlencoded")
            #expect(request.headers[.idempotencyKey].first?.text == "k1")
            #expect(try Shop.Orders.Create.route.call(for: request) == .init(draft, key: "k1"))
        }

        @Test
        func `a record whose coder is not Sendable is a form body`() throws {
            let body = HTTP.Body.form(Shop.Box.self)
            var request = HTTP.Router.Request(method: .post, target: try HTTP.Target("/boxes"))
            try body.serialize(Shop.Box(size: .large), into: &request)

            #expect(text(request.content) == "size=large")
            #expect(try body.parse(&request) == Shop.Box(size: .large))
        }

        @Test
        func `an absent optional header writes no field and reads as nil`() throws {
            let input = Shop.Orders.Create.Input(Shop.Draft(item: "pen", count: 2, giftNote: nil), key: nil)
            let request = try Shop.Orders.Create.route.request(for: input)

            #expect(request.headers[.idempotencyKey].isEmpty)
            #expect(try Shop.Orders.Create.route.call(for: request) == input)
        }

        @Test
        func `a record is a form query`() throws {
            let input = Shop.Orders.List.Input(Shop.Page(limit: 5, after: "o1"))
            let request = try Shop.Orders.List.route.request(for: input)

            #expect(request.target.reference == "/orders?limit=5&after=o1")
            #expect(try Shop.Orders.List.route.call(for: request) == input)
        }

        @Test
        func `a form query escapes every byte of a value outside the set it allows`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/orders"))
            let query = HTTP.Query.form(Shop.Page.self, allowing: .unreserved)
            try query.serialize(Shop.Page(limit: 5, after: "urn:o:1"), into: &request)

            #expect(request.target.reference == "/orders?limit=5&after=urn%3Ao%3A1")
            #expect(try query.parse(&request) == Shop.Page(limit: 5, after: "urn:o:1"))
        }

        @Test
        func `a target is a parameter`() throws {
            let address = try IETF.RFC.`3986`.URI("https://upload.example/part/7?sig=abc")
            let input = Shop.Uploads.Put.Input(to: address, "part seven")
            let request = try Shop.Uploads.Put.route.request(for: input)

            #expect(request.method == .put)
            #expect(request.target == .resource(address))
            #expect(text(request.content) == "part seven")
            #expect(try Shop.Uploads.router.call(for: request) == .put(to: address, "part seven"))
        }

        @Test
        func `a route does not read a longer path`() throws {
            var request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/orders/o1"))

            #expect(throws: HTTP.Router.Error.mismatch) {
                try Shop.Orders.List.route.parse(&request)
            }
        }
    }

    @Suite
    struct `HTTP.Router.Calls Tests` {

        @Test
        func `an interface's router reads and prints each call`() throws {
            let draft = Shop.Draft(item: "pen", count: 2, giftNote: nil)
            let calls: [Shop.Orders.Call] = [
                .create(draft, key: "k1"),
                .create(draft, key: nil),
                .list(Shop.Page(limit: nil, after: nil)),
                .list(Shop.Page(limit: 3, after: "o1")),
                .retrieve(id: "o1", expand: []),
                .retrieve(id: "o1", expand: ["items"]),
                .amend(id: "o1", Shop.Order(id: "o1", item: "ink", count: 4, giftNote: nil)),
                .cancel(id: "o1"),
                .receipt(id: "o1"),
                .watch(id: "o1"),
            ]

            for call in calls {
                #expect(try HTTP.Law.reads(call, with: Shop.Orders.router))
            }
        }

        @Test
        func `a record is a JSON body`() throws {
            let order = Shop.Order(id: "o1", item: "ink", count: 4, giftNote: nil)
            let request = try Shop.Orders.router.request(for: .amend(id: "o1", order))

            #expect(request.method == .put)
            #expect(try request.target == HTTP.Target("/orders/o1"))
            #expect(text(request.content) == #"{"id":"o1","item":"ink","count":4}"#)
            #expect(try Shop.Orders.router.call(for: request) == .amend(id: "o1", order))
        }

        @Test
        func `a router gives the target of a call`() throws {
            let target = try Shop.API.router.target(for: .orders(.retrieve(id: "o1", expand: [])))

            #expect(try target == HTTP.Target("/orders/o1"))
        }

        @Test
        func `a root's router reads and prints the calls of its children`() throws {
            let router = Shop.API.router
            let call = Shop.API.Call.orders(.retrieve(id: "o1", expand: ["items"]))
            let request = try router.request(for: call)

            #expect(request.target.reference == "/orders/o1?expand%5B0%5D=items")
            #expect(try router.call(for: request) == call)
            #expect(try router.target(for: .ping()).reference == "/ping")
            #expect(try HTTP.Law.reads(.ping(), with: router))
            #expect(try HTTP.request(Shop.API.self, for: call) == request)
        }

        @Test(.hang)
        func `the empty list of members answers no call`() async throws {
            let shop = Shop.API(sending: { (_: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                .init(status: .ok)
            })

            #expect(try await Interface.Empty<Shop.API>.answer(to: .ping(), in: shop) == nil)
        }

        @Test(.hang)
        func `each of two child interfaces answers its own calls through the parent`() async throws {
            let office = Shop.Office.holding([pen])
            let client = Shop.Office(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                await HTTP.answer(request, with: office)
            })
            let draft = Shop.Draft(item: "ink", count: 2, giftNote: nil)

            #expect(try await client.orders.retrieve(id: "o1", expand: []) == pen)
            #expect(try await client.desk.open(draft).id == "d1")
            #expect(try await Shop.Office.response(to: .orders(.retrieve(id: "o1", expand: [])), with: office)?.status == .ok)
            #expect(try await Shop.Office.response(to: .desk(.open(draft)), with: office)?.status == .ok)
        }

        @Test
        func `the router of two child interfaces reads back the call it wrote`() throws {
            let router = Shop.Office.router
            let retrieve = Shop.Office.Call.orders(.retrieve(id: "o1", expand: []))
            let open = Shop.Office.Call.desk(.open(Shop.Draft(item: "ink", count: 2, giftNote: nil)))

            #expect(try router.call(for: router.request(for: retrieve)) == retrieve)
            #expect(try router.call(for: router.request(for: open)) == open)
            #expect(throws: HTTP.Router.Error.mismatch) {
                try router.call(for: HTTP.Router.Request(method: .get, target: try HTTP.Target("/nothing")))
            }
        }

        @Test
        func `a request no operation reads is a mismatch`() throws {
            let request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/nothing"))

            #expect(throws: HTTP.Router.Error.mismatch) {
                try Shop.API.router.call(for: request)
            }
        }
    }

    @Suite
    struct `HTTP.Interface Tests` {

        @Test(.hang)
        func `one call of the client runs the same one call on the implementation behind the router`() async {
            let orders = Interface.Path<Shop.API, Shop.API>.root.appending(Shop.API.Structure.orders.self)
            #expect(
                await Interface.Laws.traces(
                    served,
                    Shop.Orders.Retrieve.self,
                    .init(id: "o2", expand: []),
                    at: orders,
                    on: .holding([pen, ink]),
                    as: [orders.call(Shop.Orders.Retrieve.self, .init(id: "o2", expand: []))]
                )
            )
            #expect(
                await Interface.Laws.traces(
                    served,
                    Shop.Orders.Cancel.self,
                    .init(id: "missing"),
                    at: orders,
                    on: .holding([pen]),
                    as: [orders.call(Shop.Orders.Cancel.self, .init(id: "missing"))]
                )
            )
            #expect(
                await Interface.Laws.traces(
                    served,
                    Shop.API.Ping.self,
                    .init(),
                    at: .root,
                    on: .holding([pen]),
                    as: [Interface.Path<Shop.API, Shop.API>.root.call(Shop.API.Ping.self, .init())]
                )
            )
        }

        @Test(.hang)
        func `an interface built from a send function calls through the answer`() async throws {
            let shop = served(.holding([pen, ink]))

            #expect(try await shop.orders.retrieve(id: "o2", expand: []) == ink)
            #expect(try await shop.orders.list(Shop.Page(limit: 1, after: nil)) == Shop.Listing(orders: [pen]))
            #expect(
                try await shop.orders.create(Shop.Draft(item: "cap", count: 3, giftNote: nil), key: "k9")
                    == Shop.Order(id: "k9", item: "cap", count: 3, giftNote: nil)
            )
            #expect(try await shop.orders.receipt(id: "o1") == Shop.Receipt(number: "r-o1"))
            try await shop.orders.cancel(id: "o1")
            try await shop.ping()
        }

        @Test(.hang)
        func `a refusal is written by the answer and read by the client as the same failure`() async {
            let shop = served(.holding([pen]))

            await #expect(throws: Shop.Failure.refused(404, "no order o7")) {
                try await shop.orders.retrieve(id: "o7", expand: [])
            }
            await #expect(throws: Shop.Failure.refused(404, "no order o7")) {
                try await shop.orders.cancel(id: "o7")
            }
            await #expect(throws: Shop.Failure.refused(422, "count")) {
                try await shop.orders.create(Shop.Draft(item: "cap", count: 0, giftNote: nil), key: nil)
            }
        }

        @Test(.hang)
        func `a send function that throws is the failure's unreachable`() async {
            let shop = Shop.API(sending: { (_: HTTP.Router.Request) async throws(Down) -> HTTP.Router.Response in
                throw Down()
            })

            await #expect(throws: Shop.Failure.offline) {
                try await shop.orders.retrieve(id: "o1", expand: [])
            }
        }

        @Test(.hang)
        func `a response the reply cannot read is the failure's unreadable`() async {
            let shop = Shop.API(sending: { (_: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                .init(status: .ok, content: bytes("not json"))
            })

            await #expect(throws: Shop.Failure.garbled(.malformed)) {
                try await shop.orders.retrieve(id: "o1", expand: [])
            }
        }

        @Test(.hang)
        func `the answer to a request no operation reads is not found`() async throws {
            let request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/nothing"))

            #expect(await HTTP.answer(request, with: Shop.API.holding([])).status == .notFound)
        }

        @Test
        func `an interface is addressed by the requests of its operations, and of its members', and no other`() throws {
            func addressed(_ method: HTTP.Method, _ target: String, _ content: String? = nil) throws -> Bool {
                Shop.API.addressed(.init(method: method, target: try HTTP.Target(target), content: content.map(bytes)))
            }

            #expect(try Shop.API.addressed(Shop.API.router.request(for: .ping())))
            #expect(try Shop.API.addressed(Shop.API.router.request(for: .orders(.retrieve(id: "o1", expand: [])))))
            #expect(try addressed(.get, "/orders?limit=many"))
            #expect(try addressed(.put, "/orders/o1", "not json"))
            #expect(try !addressed(.get, "/nothing"))
            #expect(try !addressed(.post, "/ping"))
        }

        @Test(.hang)
        func `the answer to a value that does not fit says where, and a response leaves it to another`() async throws {
            let request = HTTP.Router.Request(method: .get, target: try HTTP.Target("/orders?limit=many"))

            let answer = await HTTP.answer(request, with: Shop.API.holding([]))
            #expect(answer.status == .badRequest)
            #expect(answer.content == bytes("query limit: expected Int (invalid value)"))
            #expect(try await Shop.API.response(to: request, with: Shop.API.holding([])) == nil)
        }

        @Test(.hang)
        func `a call sent through the answer equals the implementation called directly`() async {
            let shop = Shop.API.holding([pen, ink])
            let orders = Interface.Path<Shop.API, Shop.API>.root.appending(Shop.API.Structure.orders.self)

            #expect(await HTTP.Law.answers(Shop.Orders.Retrieve.self, .init(id: "o2", expand: []), at: orders, as: shop))
            #expect(await HTTP.Law.answers(Shop.Orders.Retrieve.self, .init(id: "o7", expand: []), at: orders, as: shop))
            #expect(await HTTP.Law.answers(Shop.Orders.List.self, .init(Shop.Page(limit: 1, after: nil)), at: orders, as: shop))
            #expect(await HTTP.Law.answers(Shop.Orders.Receipt.self, .init(id: "o1"), at: orders, as: shop))
            #expect(await HTTP.Law.answers(Shop.Orders.Retrieve.self, .init(id: "o1", expand: []), as: .holding([pen])))
        }

        @Test(.hang)
        func `a call without an answer sent through the answer is refused as the implementation called directly refuses it`() async {
            let shop = Shop.API.holding([pen, ink])
            let orders = Interface.Path<Shop.API, Shop.API>.root.appending(Shop.API.Structure.orders.self)

            #expect(await HTTP.Law.answers(Shop.Orders.Cancel.self, .init(id: "missing"), at: orders, as: shop))
            #expect(await HTTP.Law.answers(Shop.API.Ping.self, .init(), as: shop))
        }

        @Test(.hang)
        func `an operation whose output is a sequence is read from the answer's chunks`() async throws {
            let shop = served(.holding([pen]))
            var lines: [String] = []

            for try await line in try await shop.orders.watch(id: "o1") {
                lines.append(line)
            }

            #expect(lines == ["placed o1", "shipped o1"])
        }

        static let unrouted: [(signs: [String: Maze.Sign], status: HTTP.Status, detail: String)] = [
            ([:], .notFound, "no route"),
            (["enter": .refused], .badRequest, "header enter: expected an open door"),
            (["enter": .malformed], .badRequest, "malformed"),
        ]

        @Test(.hang, arguments: unrouted)
        func `a router error is answered by the interface's own failure`(
            signs: [String: Maze.Sign],
            status: HTTP.Status,
            detail: String
        ) async {
            let api = Locker.API(enter: { _ in .init(number: "enter") })

            let answer = await HTTP.answer(Maze.request(signs), with: api)

            #expect(answer.status == status)
            #expect(answer.headers[.contentType].map(\.text) == ["application/problem+json"])
            #expect(text(answer.content) == detail)
        }
    }

    @Suite
    struct `HTTP.Reply.Redirect Tests` {

        @Test(.hang)
        func `a form post is answered with a redirect to a page, as a success and as a refusal`() async throws {
            let membership = Shop.Membership.joining
            let client = Shop.Membership(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                await HTTP.answer(request, with: membership)
            })

            let request = try Shop.Membership.Join.route.request(for: .init(Shop.Signup(email: "ada@example.com")))
            #expect(request.method == .post)
            #expect(request.headers[.contentType].first?.text == "application/x-www-form-urlencoded")
            #expect(text(request.content) == "email=ada%40example.com")

            let welcomed = await HTTP.answer(request, with: membership)
            #expect(welcomed.status == .seeOther)
            #expect(welcomed.headers[.location].first?.text == "/welcome/ada@example.com")
            #expect(welcomed.content == nil)

            let refused = await HTTP.answer(
                try Shop.Membership.Join.route.request(for: .init(Shop.Signup(email: "ada"))),
                with: membership
            )
            #expect(refused.status == .seeOther)
            #expect(refused.headers[.location].first?.text == "/signup/email")

            #expect(try await client.join(Shop.Signup(email: "ada@example.com")) == Shop.Member(email: "ada@example.com"))
            await #expect(throws: Shop.Rejected.retry("email")) {
                try await client.join(Shop.Signup(email: "ada"))
            }
            #expect(await HTTP.Law.answers(Shop.Membership.Join.self, .init(Shop.Signup(email: "ada@example.com")), as: membership))
            #expect(await HTTP.Law.answers(Shop.Membership.Join.self, .init(Shop.Signup(email: "ada")), as: membership))
        }
    }

    @Suite
    struct `HTTP.Reply Tests` {

        @Test
        func `one reply, generic in the output, reads and writes an output and a failure`() throws {
            var written = HTTP.Router.Response.blank
            try reply(Shop.Order.self).serialize(.right(pen), into: &written)
            #expect(written.status == .ok)
            #expect(try reply(Shop.Order.self).parse(&written) == .right(pen))

            var listed = HTTP.Router.Response.blank
            try reply(Shop.Listing.self).serialize(.right(Shop.Listing(orders: [pen, ink])), into: &listed)
            #expect(try reply(Shop.Listing.self).parse(&listed) == .right(Shop.Listing(orders: [pen, ink])))

            var refused = HTTP.Router.Response.blank
            try reply(Shop.Order.self).serialize(.left(.refused(409, "taken")), into: &refused)
            #expect(refused.status == .conflict)
            #expect(text(refused.content) == "taken")
            #expect(try reply(Shop.Order.self).parse(&refused) == .left(.refused(409, "taken")))
        }

        @Test
        func `an operation's reply follows from its output and its failure`() throws {
            var written = HTTP.Router.Response.blank
            try Shop.Orders.Retrieve.reply.serialize(.right(ink), into: &written)
            #expect(written.headers[.contentType].first?.text == "application/json")
            #expect(text(written.content) == #"{"id":"o2","item":"ink","count":1,"gift_note":"for you"}"#)

            var receipt = HTTP.Router.Response.blank
            try Shop.Orders.Receipt.reply.serialize(.right(Shop.Receipt(number: "r-1")), into: &receipt)
            #expect(receipt.headers[.receiptNumber].first?.text == "r-1")

            var cancelled = HTTP.Router.Response.blank
            try HTTP.Reply.Answer(HTTP.Reply.Ignored(), or: Shop.Failure.refusal).serialize(.right(()), into: &cancelled)
            #expect(cancelled.status == .noContent)
        }

        @Test
        func `a reply whose refusal refuses a value is read as a success`() throws {
            func welcomed(_ page: Shop.Screen) throws(HTTP.Router.Error) -> Shop.Member {
                guard case .welcome(let email) = page else { throw .mismatch }
                return Shop.Member(email: email)
            }
            func refused(_ page: Shop.Screen) throws(HTTP.Router.Error) -> Shop.Rejected {
                throw .refused(.init(.query("retry"), expected: "a field"))
            }
            let answer = HTTP.Reply.Answer(
                HTTP.Reply.Redirect(to: Shop.Screens()).map(
                    to: welcomed,
                    from: { (member: Shop.Member) throws(HTTP.Router.Error) -> Shop.Screen in .welcome(member.email) }
                ),
                or: HTTP.Reply.Redirect(to: Shop.Screens()).map(
                    to: refused,
                    from: { (_: Shop.Rejected) throws(HTTP.Router.Error) -> Shop.Screen in throw .unprintable }
                )
            )
            var response = HTTP.Router.Response.blank
            try answer.serialize(.right(Shop.Member(email: "a@example.org")), into: &response)
            #expect(try answer.parse(&response) == .right(Shop.Member(email: "a@example.org")))
        }

        @Test
        func `an acknowledgement is read only from a successful status`() throws {
            var done = HTTP.Router.Response(status: .noContent)
            try HTTP.Reply.Ignored().parse(&done)

            var moved = HTTP.Router.Response(status: .seeOther)
            #expect(throws: HTTP.Router.Error.malformed) {
                try HTTP.Reply.Ignored().parse(&moved)
            }
        }

        @Test
        func `a failure that is not a refusal cannot be written`() {
            var response = HTTP.Router.Response.blank

            #expect(throws: HTTP.Router.Error.unprintable) {
                try Shop.Orders.Retrieve.reply.serialize(.left(.offline), into: &response)
            }
        }
    }
#endif
