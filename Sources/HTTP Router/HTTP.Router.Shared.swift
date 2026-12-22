public import Coder
public import HTTP
import Parser
import Serializer

extension HTTP.Router {

    public struct Shared<Route: ~Copyable>: Sendable {
        let reading: @Sendable (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Route
        let printing: @Sendable (borrowing Route, inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Void

        public init<Router: Coding>(
            @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> _ router: @escaping @Sendable () -> Router
        )
        where
            Router.Input == HTTP.Router.Request,
            Router.Output == Route,
            Router.Output: ~Copyable & Escapable,
            Router.Buffer == HTTP.Router.Request,
            Router.Failure == HTTP.Router.Error
        {
            let shelf = Shelf(router)
            self.reading = { (input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Route in
                try shelf.lending { (router: borrowing Router) throws(HTTP.Router.Error) -> Route in
                    try router.parse(&input)
                }
            }
            self.printing = { (route: borrowing Route, buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) in
                try shelf.lending { (router: borrowing Router) throws(HTTP.Router.Error) in
                    try router.serialize(route, into: &buffer)
                }
            }
        }
    }
}

extension HTTP.Router.Shared: Coding, Parsing, Serializing where Route: ~Copyable {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Route

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Route {
        try reading(&input)
    }

    public borrowing func serialize(
        _ output: borrowing Route,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try printing(output, &buffer)
    }
}
