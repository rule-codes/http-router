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
        var attempt = input
        do throws(HTTP.Router.Error) {
            let output = try route.parse(&attempt)
            input = attempt
            return output
        } catch {
            guard error == .mismatch, input.method == .head else {
                throw error
            }
        }
        var fallback = input
        fallback.method = .get
        let output = try route.parse(&fallback)
        fallback.method = .head
        input = fallback
        return output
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
        do throws(HTTP.Router.Error) {
            let output = try read(&attempt)
            request = attempt
            return output
        } catch {
            guard error == .mismatch, request.method == .head else {
                throw error
            }
        }
        var fallback = request
        fallback.method = .get
        let output = try read(&fallback)
        fallback.method = .head
        request = fallback
        return output
    }
}
