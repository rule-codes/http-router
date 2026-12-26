public import HTTP

extension HTTP.Router {

    public enum Error: Swift.Error, Hashable, Sendable {

        case mismatch

        indirect case refused(HTTP.Router.Refusal)

        case malformed

        case unprintable
    }
}

extension HTTP.Router.Error {

    public var isAbsent: Swift.Bool {
        switch self {
        case .mismatch, .refused: true
        case .malformed, .unprintable: false
        }
    }

    public func after(_ earlier: Self) -> Self {
        guard isAbsent, case .refused = earlier else { return self }
        return earlier
    }

    public func placed(in request: HTTP.Router.Request) -> Self {
        guard case .refused(let refusal) = self else { return self }
        return .refused(refusal.placed(in: request))
    }
}
