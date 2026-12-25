public import HTTP

extension HTTP.Body.Text {

    public enum Error: Swift.Error, Sendable, Hashable {

        case encoding
    }
}
