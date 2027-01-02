#if Stream && Interface && JSON
    extension HTTP.Router.Laws {
        public static func streams<Streaming: HTTP.Streaming>(
            streaming _: Streaming.Type,
            _ input: Streaming.Input,
            with owner: Streaming.Owner
        ) async throws(HTTP.Router.Error) -> Bool
        where Streaming.Input: Copyable, Streaming.Part: Equatable, Streaming.Failure: Equatable {
            let response = try await Streaming.answer(to: input, with: owner).whole()
            let transport = HTTP.Sending<Never> { _ in response }
            let direct: (parts: [Streaming.Part], failure: Streaming.Failure?)
            do throws(Streaming.Failure) {
                direct = await drain(try await Streaming.run(owner, input))
            } catch {
                direct = ([], error)
            }
            let read: (parts: [Streaming.Part], failure: Streaming.Failure?)
            do throws(Streaming.Failure) {
                read = await drain(try await Streaming.output(of: .blank, over: transport))
            } catch {
                read = ([], error)
            }
            return direct == read
        }

        public static func heads<Headed: HTTP.Headed>(
            _: Headed.Type,
            _ input: Headed.Input,
            with owner: Headed.Owner
        ) async throws(HTTP.Router.Error) -> Bool
        where Headed.Input: Copyable, Headed.Part: Equatable, Headed.Failure: Equatable, Headed.Headers.Output: Equatable {
            let response = try await Headed.answer(to: input, with: owner).whole()
            let transport = HTTP.Sending<Never> { _ in response }
            do throws(Headed.Failure) {
                let direct = try await Headed.run(owner, input)
                let read = try await Headed.output(of: .blank, over: transport)
                let sent = await drain(direct.body)
                let received = await drain(read.body)
                return direct.status == read.status && direct.headers == read.headers && sent == received
            } catch {
                return false
            }
        }

        static func drain<Part, Failure: Equatable>(
            _ sequence: Async.Sequence.Witness<Part, Failure>
        ) async -> (parts: [Part], failure: Failure?) {
            var parts: [Part] = []
            var iterator = sequence.makeAsyncIterator()
            do throws(Failure) {
                while let part = try await iterator.next() { parts.append(part) }
                return (parts, nil)
            } catch {
                return (parts, error)
            }
        }
    }
#endif
