public import HTTP

extension HTTP.Router.Refusal {

    public enum Place: Sendable, Hashable {

        case path(Swift.Int)

        case query(Swift.String)

        case header(Swift.String)
    }
}
