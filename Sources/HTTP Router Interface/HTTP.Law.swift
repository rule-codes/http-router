#if Interface
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    public import Operation
    public import Interface

    extension HTTP {

        public enum Law {}
    }

    extension HTTP.Law {

        public static func reads<Router: Coding>(
            _ call: Router.Output,
            with router: Router
        ) throws(HTTP.Router.Error) -> Bool
        where
            Router.Input == HTTP.Router.Request,
            Router.Buffer == HTTP.Router.Request,
            Router.Output: Equatable & Copyable & Escapable,
            Router.Failure == HTTP.Router.Error
        {
            try router.call(for: try router.request(for: call)) == call
        }

        public static func answers<Root: HTTP.Interface & Sendable, Head: HTTP.Answered>(
            _: Head.Type,
            _ input: Head.Input,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            as implementation: Root
        ) async -> Bool
        where Head.Input: Copyable, Head.Output: Equatable & Copyable, Head.Failure: Equatable {
            let client = Root(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                await HTTP.answer(request, with: implementation)
            })
            let direct: Result<Head.Output, Head.Failure>
            do throws(Head.Failure) {
                direct = .success(try await Head.run(path.child(of: implementation), input))
            } catch {
                direct = .failure(error)
            }
            let sent: Result<Head.Output, Head.Failure>
            do throws(Head.Failure) {
                sent = .success(try await Head.run(path.child(of: client), input))
            } catch {
                sent = .failure(error)
            }
            return direct == sent
        }

        public static func answers<Head: HTTP.Answered>(
            _ operation: Head.Type,
            _ input: Head.Input,
            as implementation: Head.Owner
        ) async -> Bool
        where Head.Owner: HTTP.Interface & Sendable, Head.Input: Copyable, Head.Output: Equatable & Copyable, Head.Failure: Equatable {
            await answers(operation, input, at: .root, as: implementation)
        }

        public static func answers<Root: HTTP.Interface & Sendable, Head: HTTP.Acknowledged>(
            _: Head.Type,
            _ input: Head.Input,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            as implementation: Root
        ) async -> Bool
        where Head.Input: Copyable, Head.Failure: Equatable {
            let client = Root(sending: { (request: HTTP.Router.Request) async throws(Never) -> HTTP.Router.Response in
                await HTTP.answer(request, with: implementation)
            })
            return await refusal(of: Head.self, input, by: path.child(of: implementation))
                == refusal(of: Head.self, input, by: path.child(of: client))
        }

        public static func answers<Head: HTTP.Acknowledged>(
            _ operation: Head.Type,
            _ input: Head.Input,
            as implementation: Head.Owner
        ) async -> Bool
        where Head.Owner: HTTP.Interface & Sendable, Head.Input: Copyable, Head.Failure: Equatable {
            await answers(operation, input, at: .root, as: implementation)
        }

        #if !hasFeature(Embedded)
            public static func promises<Head: Interface::Interface.Operation.Declared>(_ operation: Head.Type, by method: HTTP.Method) -> Bool {
                (!method.isSafe || operation is any Operation::Operation.Safe.Type)
                    && (!method.isIdempotent || operation is any Operation::Operation.Idempotent.Type)
            }
        #endif

        static func refusal<Head: HTTP.Acknowledged>(
            of _: Head.Type,
            _ input: Head.Input,
            by owner: Head.Owner
        ) async -> Head.Failure? where Head.Input: Copyable {
            do throws(Head.Failure) {
                try await Head.run(owner, input)
                return nil
            } catch {
                return error
            }
        }
    }
#endif
