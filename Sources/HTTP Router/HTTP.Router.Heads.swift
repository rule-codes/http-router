public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Router {

    public struct Heads<Route: Coding>
    where
        Route.Input == HTTP.Router.Request,
        Route.Buffer == HTTP.Router.Request,
        Route.Failure == HTTP.Router.Error,
        Route.Output: ~Copyable & Escapable
    {

        public let route: Route

        public init(_ route: Route) {
            self.route = route
        }
    }
}

extension HTTP.Router.Heads: Sendable where Route: Sendable {}

extension HTTP.Router.Heads: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Route.Output

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Route.Output {
        let heads = copy self
        return try HTTP.Router.reading(&input) { (request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Route.Output in
            try heads.route.parse(&request)
        }
    }

    public borrowing func serialize(
        _ output: borrowing Route.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try route.serialize(output, into: &buffer)
    }
}

extension HTTP.Router {

    public static func reading<Output: ~Copyable>(
        _ request: inout HTTP.Router.Request,
        with read: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Output
    ) throws(HTTP.Router.Error) -> Output {
        var attempt = request
        let first: HTTP.Router.Error
        do throws(HTTP.Router.Error) {
            let output = try read(&attempt)
            request = attempt
            return output
        } catch {
            guard error.isAbsent, request.method == .head else {
                throw error
            }
            first = error
        }
        var fallback = request
        fallback.method = .get
        let output: Output
        do throws(HTTP.Router.Error) {
            output = try read(&fallback)
        } catch {
            throw error.after(first)
        }
        fallback.method = .head
        request = fallback
        return output
    }
}

extension HTTP.Router.Heads: Swift.Equatable where Route: Swift.Equatable {}
extension HTTP.Router.Heads: Swift.Hashable where Route: Swift.Hashable {}
