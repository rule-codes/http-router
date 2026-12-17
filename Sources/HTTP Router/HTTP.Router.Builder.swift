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

    public static func buildFinalResult<Count: Coder.Choice.Balanced.`Protocol`>(
        _ count: Count
    ) -> Count.Folded
    where
        Count.Folded.Input == HTTP.Router.Request,
        Count.Folded.Output == Output,
        Count.Folded.Buffer == HTTP.Router.Request,
        Count.Folded.Failure == HTTP.Router.Error
    {
        count.folded(absent: .mismatch)
    }
}
