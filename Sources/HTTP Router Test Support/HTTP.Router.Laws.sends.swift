#if Interface
    extension HTTP.Router.Laws {
        public static func sends<Transport: HTTP.Transport>(
            _ transport: Transport,
            _ request: HTTP.Router.Request
        ) async -> Bool {
            let sent: HTTP.Status?
            do throws(Transport.Failure) {
                sent = try await transport.send(request).status
            } catch {
                sent = nil
            }
            let streamed: HTTP.Status?
            do throws(Transport.Failure) {
                streamed = try await transport.stream(request).status
            } catch {
                streamed = nil
            }
            return sent == streamed
        }

        public static func refuses<Failure: HTTP.Failure & Equatable>(_ failure: Failure, at status: HTTP.Status) -> Bool {
            guard let response = failure.response(at: status) else { return false }
            return Failure.interrupted(by: response) == failure
        }

        public static func replies<Coded: HTTP.Reply.Coded & Equatable>(_ value: Coded) throws(HTTP.Router.Error) -> Bool {
            var response = HTTP.Router.Response.blank
            try Coded.reply.serialize(value, into: &response)
            return try Coded.reply.parse(&response) == value
        }

        public static func reads<Root: HTTP.Interface>(
            interface _: Root.Type,
            _ call: Root.Call
        ) throws(HTTP.Router.Error) -> Bool
        where Root.Call: Equatable {
            try Root.router.call(for: try Root.router.request(for: call)) == call
        }

        public static func routes<Routed: HTTP.Routed>(
            _: Routed.Type,
            _ input: Routed.Input
        ) throws(HTTP.Router.Error) -> Bool
        where Routed.Input: Equatable & Copyable {
            var request = try HTTP.request(Routed.route, for: input)
            return try Routed.route.parse(&request) == input
        }

        public static func reads<Operations: HTTP.Router.Operations>(
            operations _: Operations.Type,
            _ call: Operations.Owner.Call
        ) throws(HTTP.Router.Error) -> Bool
        where Operations.Owner.Call: Equatable {
            var request = HTTP.Router.Request.blank
            guard try Operations.request(for: call, into: &request) else { return false }
            return try Operations.call(strictly: &request) == call
        }

        public static func reads<Members: HTTP.Router.Members>(
            members _: Members.Type,
            _ call: Members.Parent.Call
        ) throws(HTTP.Router.Error) -> Bool
        where Members.Parent.Call: Equatable {
            var request = HTTP.Router.Request.blank
            guard try Members.request(for: call, into: &request) else { return false }
            return try Members.call(strictly: &request) == call
        }

        public static func answers<Operations: HTTP.Operations>(
            operations _: Operations.Type,
            _ call: Operations.Owner.Call,
            with owner: Operations.Owner
        ) async throws(HTTP.Router.Error) -> Bool {
            var request = HTTP.Router.Request.blank
            guard try Operations.request(for: call, into: &request) else { return false }
            let direct = try await Operations.answer(to: call, with: owner)?.whole()
            let routed = try await Operations.answer(to: request, with: owner)?.whole()
            return same(direct, routed)
        }

        public static func answers<Members: HTTP.Members>(
            members _: Members.Type,
            _ call: Members.Parent.Call,
            in parent: Members.Parent
        ) async throws(HTTP.Router.Error) -> Bool {
            var request = HTTP.Router.Request.blank
            guard try Members.request(for: call, into: &request) else { return false }
            let direct = try await Members.answer(to: call, in: parent)?.whole()
            let routed = try await Members.answer(to: request, in: parent)?.whole()
            return same(direct, routed)
        }

        public static func responds<Answered: HTTP.Answered>(
            _: Answered.Type,
            _ input: Answered.Input,
            with owner: Answered.Owner
        ) async throws(HTTP.Router.Error) -> Bool
        where Answered.Input: Copyable {
            let response = try await Answered.response(to: input, with: owner)
            let answer = try await Answered.answer(to: input, with: owner).whole()
            return same(response, answer)
        }

        public static func replies<Operation: HTTP.Operation>(
            _: Operation.Type,
            _ output: Operation.Output
        ) throws(HTTP.Router.Error) -> Bool
        where Operation.Output: Equatable & Copyable {
            var response = HTTP.Router.Response.blank
            try Operation.reply.serialize(.right(output), into: &response)
            switch try Operation.reply.parse(&response) {
            case .left:
                return false

            case .right(let read):
                return read == output
            }
        }

        public static func acknowledges<Acknowledged: HTTP.Acknowledged>(
            _: Acknowledged.Type,
            _ input: Acknowledged.Input,
            with owner: Acknowledged.Owner
        ) async throws(HTTP.Router.Error) -> Bool
        where Acknowledged.Input: Copyable, Acknowledged.Failure: Equatable {
            let response = try await Acknowledged.response(to: input, with: owner)
            let transport = HTTP.Sending<Never> { _ in response }
            var direct: Acknowledged.Failure?
            do throws(Acknowledged.Failure) {
                try await Acknowledged.run(owner, input)
            } catch {
                direct = error
            }
            var read: Acknowledged.Failure?
            do throws(Acknowledged.Failure) {
                try await Acknowledged.output(of: .blank, over: transport)
            } catch {
                read = error
            }
            return direct == read
        }

        public static func streams<Streamed: HTTP.Streamed>(
            _: Streamed.Type,
            _ output: @Sendable () -> Streamed.Output
        ) async throws(HTTP.Router.Error) -> Bool {
            let written = try await Streamed.response(writing: output())
            let status = written.status
            let bytes = try await collect(written.content)
            let response = try await Streamed.response(writing: output())
            let read: Streamed.Output
            do throws(Streamed.Failure) {
                read = try Streamed.output(reading: response)
            } catch {
                return false
            }
            let rewritten = try await Streamed.response(writing: read)
            let again = rewritten.status
            return try await collect(rewritten.content) == bytes && again == status
        }

        static func collect(
            _ content: Async.Sequence.Witness<[Byte], HTTP.Router.Error>?
        ) async throws(HTTP.Router.Error) -> [Byte] {
            guard let content else { return [] }
            var bytes: [Byte] = []
            var iterator = content.makeAsyncIterator()
            while let chunk = try await iterator.next() { bytes += chunk }
            return bytes
        }

        static func same(_ first: HTTP.Router.Response?, _ second: HTTP.Router.Response?) -> Bool {
            first?.status == second?.status && first?.content == second?.content
        }
    }
#endif
