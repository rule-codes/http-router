#if Interface && JSON && Form
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import HTTP_Router_Test_Support
    import IETF_RFC_9110
    import Interface
    import Standard_Library_Extensions_Test_Support
    import Testing

    private struct Courier: HTTP.Transport {
        typealias Chunks = HTTP.Sending<Never>.Whole

        var name = "own"

        func send(_ request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response {
            .init(status: .ok, headers: [HTTP.Field(name: .receiptNumber, value: .init(unchecked: name))])
        }

        func stream(_ request: HTTP.Router.Request) async throws(Never) -> HTTP.Message.Response<Chunks> { .init(status: .ok) }

        func addressed(_ request: HTTP.Router.Request) -> Self { Self(name: "addressed") }
    }

    private struct Down: Swift.Error {}

    @Suite(.hang)
    struct `HTTP.Answered Tests` {

        @Test
        func `the laws of operations and their answers hold`() async throws {
            let pen = Shop.Order(id: "o1", item: "pen", count: 2, giftNote: nil)
            let orders = Shop.Orders.holding([pen])
            let shop = Shop.API.holding([pen])

            #expect(await HTTP.Router.Laws.sends(Courier(), .blank))
            #expect(HTTP.Router.Laws.refuses(Shop.Failure.refused(410, "gone"), at: .init(410)))
            #expect(try HTTP.Router.Laws.replies(Shop.Receipt(number: "7")))
            #expect(try HTTP.Router.Laws.replies(Shop.Orders.Retrieve.self, pen))
            #expect(try HTTP.Router.Laws.reads(interface: Shop.Orders.self, .retrieve(id: "o1", expand: [])))
            #expect(try HTTP.Router.Laws.routes(Shop.Ledger.Line.self, .init(account: "a", number: 1)))
            #expect(try HTTP.Router.Laws.reads(operations: Shop.Orders.Structure.Operations.self, .cancel(id: "o1")))
            #expect(try HTTP.Router.Laws.reads(members: Shop.API.Structure.Members.self, .orders(.cancel(id: "o1"))))
            #expect(
                try await HTTP.Router.Laws.answers(
                    operations: Shop.Orders.Structure.Operations.self,
                    .retrieve(id: "o1", expand: []),
                    with: orders
                )
            )
            #expect(
                try await HTTP.Router.Laws.answers(
                    members: Shop.API.Structure.Members.self,
                    .orders(.retrieve(id: "o1", expand: [])),
                    in: shop
                )
            )
            #expect(try await HTTP.Router.Laws.responds(Shop.Orders.Retrieve.self, .init(id: "o1", expand: []), with: orders))
            #expect(try await HTTP.Router.Laws.acknowledges(Shop.Orders.Cancel.self, .init(id: "o1"), with: orders))
            #expect(
                try await HTTP.Router.Laws.streams(Shop.Orders.Watch.self) {
                    AsyncThrowingStream { continuation in
                        continuation.yield("packed")
                        continuation.yield("sent")
                        continuation.finish()
                    }
                }
            )
        }

        @Test
        func `only an operation whose request names its address is sent by the addressed transport`() async throws {
            let maze = Maze.API(over: Courier())

            #expect(try await maze.enter() == .init(number: "own"))
            #expect(try await maze.leave() == .init(number: "addressed"))
        }

        @Test
        func `an answer that cannot be written is an internal error`() async throws {
            let maze = Maze.API(
                enter: { _ throws(Shop.Failure) in throw .offline },
                leave: { _ in .init(number: "") },
                left: Maze.api.left,
                right: Maze.api.right
            )

            let answer = await HTTP.answer(Maze.request(["enter": .open]), with: maze)

            #expect(answer.status == .internalServerError)
            #expect(answer.content == nil)
        }
    }

    @Suite(.hang)
    struct `HTTP.Streamed Tests` {

        private static func orders(refusing failure: Shop.Failure) -> Shop.Orders {
            let held = Shop.Orders.holding([])
            return Shop.Orders(
                create: { _ throws(Shop.Failure) in throw failure },
                list: { _ throws(Shop.Failure) in throw failure },
                retrieve: { _ throws(Shop.Failure) in throw failure },
                amend: { _ throws(Shop.Failure) in throw failure },
                cancel: { input throws(Shop.Failure) in try await held.cancel(id: input.id) },
                receipt: { _ throws(Shop.Failure) in throw failure },
                watch: { _ throws(Shop.Failure) in throw failure }
            )
        }

        @Test
        func `a refusal before the stream is the answer`() async throws {
            let orders = Self.orders(refusing: .refused(410, "gone"))
            let answer = await HTTP.answer(try Shop.Orders.router.request(for: .watch(id: "o1")), with: orders)

            #expect(answer.status == HTTP.Status(410))
            #expect(text(answer.content) == "gone")
        }

        @Test
        func `a refusal is also the whole response`() async throws {
            let orders = Self.orders(refusing: .refused(410, "gone"))
            let response = try await Shop.Orders.Watch.response(to: .init(id: "o1"), with: orders)

            #expect(response.status == HTTP.Status(410))
            #expect(text(response.content) == "gone")
        }

        @Test
        func `a stream that is not sent is the failure's unreachable`() async {
            let shop = Shop.Orders(sending: { (_: HTTP.Router.Request) async throws(Down) -> HTTP.Router.Response in throw Down() })

            await #expect(throws: Shop.Failure.offline) { _ = try await shop.watch(id: "o1") }
        }

        @Test
        func `whole content is one chunk, and none without content`() async {
            var chunks = HTTP.Sending<Never>.Whole(bytes("a")).makeAsyncIterator()
            #expect(await chunks.next() == bytes("a"))
            #expect(await chunks.next() == nil)
            var none = HTTP.Sending<Never>.Whole(nil).makeAsyncIterator()
            #expect(await none.next() == nil)
        }
    }

    @Suite
    struct `HTTP.Failure Tests` {

        @Test
        func `an error within a stream is read as the refusal of an internal error`() {
            #expect(Shop.Failure.interrupted(by: bytes("busy")) == .refused(500, "busy"))
        }

        @Test
        func `an error within a stream that is no refusal is unreadable`() {
            #expect(Shop.Failure.interrupted(by: HTTP.Router.Response(status: .ok)) == .garbled(.mismatch))
        }
    }

    @Suite(.hang)
    struct `HTTP.Law Tests` {

        private static let lost = Shop.Orders(
            create: { _ throws(Shop.Failure) in throw .offline },
            list: { _ throws(Shop.Failure) in throw .offline },
            retrieve: { _ throws(Shop.Failure) in throw .offline },
            amend: { _ throws(Shop.Failure) in throw .offline },
            cancel: { _ throws(Shop.Failure) in throw .offline },
            receipt: { _ throws(Shop.Failure) in throw .offline },
            watch: { _ throws(Shop.Failure) in throw .offline }
        )

        @Test
        func `a failure that the answer cannot carry breaks the law`() async {
            #expect(await !HTTP.Law.answers(Shop.Orders.Retrieve.self, .init(id: "o1", expand: []), as: Self.lost))
            #expect(await !HTTP.Law.answers(Shop.Orders.Cancel.self, .init(id: "o1"), as: Self.lost))
        }
    }
#endif
