public import HTTP

extension HTTP.Body.Text {

    public enum Error: Swift.Error, Hashable {

        case encoding
    }
}
