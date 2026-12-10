public import HTTP

extension HTTP.Query {

    public struct Pair: Sendable, Hashable {

        public let name: Swift.String

        public let value: Swift.String

        public init(_ name: Swift.String, _ value: Swift.String) {
            self.name = name
            self.value = value
        }
    }
}
