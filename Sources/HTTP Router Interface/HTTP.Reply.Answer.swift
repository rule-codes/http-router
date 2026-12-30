#if Interface
    public import IETF_RFC_9110
    public import Coder
    public import Either
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Reply
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Answer<Success: Coding, Refusal: Coding>
        where
            Success.Input == HTTP.Router.Response,
            Success.Buffer == HTTP.Router.Response,
            Success.Output: Copyable & Escapable,
            Success.Failure == HTTP.Router.Error,
            Refusal.Input == HTTP.Router.Response,
            Refusal.Buffer == HTTP.Router.Response,
            Refusal.Output: Swift.Error,
            Refusal.Failure == HTTP.Router.Error
        {
            public let success: Success

            public let refusal: Refusal

            public init(_ success: Success, or refusal: Refusal) {
                self.success = success
                self.refusal = refusal
            }
        }
    }

    extension HTTP.Reply.Answer: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Either<Refusal.Output, Success.Output>

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(
            _ input: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) -> Either<Refusal.Output, Success.Output> {
            var attempt = input
            do throws(HTTP.Router.Error) {
                let refused = try refusal.parse(&attempt)
                input = attempt
                return .left(refused)
            } catch {
                guard error.isAbsent else {
                    throw error
                }
            }
            return .right(try success.parse(&input))
        }

        public borrowing func serialize(
            _ output: borrowing Either<Refusal.Output, Success.Output>,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let answer = copy output
            switch answer {
            case .left(let refused):
                try refusal.serialize(refused, into: &buffer)

            case .right(let value):
                try success.serialize(value, into: &buffer)
            }
        }
    }

    extension HTTP.Reply.Answer: Swift.Sendable where Success: Swift.Sendable, Refusal: Swift.Sendable {}
    extension HTTP.Reply.Answer: Swift.Equatable where Success: Swift.Equatable, Refusal: Swift.Equatable {}
    extension HTTP.Reply.Answer: Swift.Hashable where Success: Swift.Hashable, Refusal: Swift.Hashable {}
#endif
