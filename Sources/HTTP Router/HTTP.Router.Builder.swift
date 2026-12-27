public import Coder
public import HTTP

extension HTTP.Router {

    // TRACKING: rule-codes/toolchain-issues#112. The routes nest as a balanced tree only until the runtime is fixed; then
    // they nest Coder.Choice.Two directly.
    @resultBuilder
    public struct Builder<Output: ~Copyable>: Coder.Choice.Balanced.Building {}
}

extension HTTP.Router.Builder where Output: ~Copyable {

    public static func buildExpression<Route: Coding>(
        _ route: Route
    ) -> Coder.Choice.Balanced.Leaf<Route>
    where
        Route.Input == HTTP.Router.Request,
        Route.Output == Output,
        Route.Output: ~Copyable & Escapable,
        Route.Buffer == HTTP.Router.Request,
        Route.Failure == HTTP.Router.Error
    {
        .init(route)
    }

    public static func buildPartialBlock<Next>(
        first next: Next
    ) -> Coder.Choice.Balanced.Top<Next> {
        .init(next)
    }

    public static func buildPartialBlock<Higher, Next>(
        accumulated count: Coder.Choice.Balanced.Vacant<Higher>,
        next: Next
    ) -> Coder.Choice.Balanced.Full<Next, Higher> {
        .init(next, count.higher)
    }

    public static func buildFinalResult<Count: HTTP.Router.Trying>(
        _ count: Count
    ) -> HTTP.Router.Routes<Count>
    where Count.Folded.Output == Output {
        .init(count)
    }
}

extension HTTP.Router.Builder: Swift.Sendable where Output: Swift.Sendable {}
extension HTTP.Router.Builder: Swift.Equatable where Output: Swift.Equatable {}
extension HTTP.Router.Builder: Swift.Hashable where Output: Swift.Hashable {}
