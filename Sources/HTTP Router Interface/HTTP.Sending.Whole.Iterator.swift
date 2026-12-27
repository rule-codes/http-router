#if Interface
    public import Byte
    public import HTTP

    extension HTTP.Sending.Whole {

        public struct Iterator {

            var content: [Byte]?

            init(_ content: [Byte]?) {
                self.content = content
            }
        }
    }

    extension HTTP.Sending.Whole.Iterator: AsyncIteratorProtocol {

        public mutating func next(isolation actor: isolated (any Actor)? = #isolation) async -> [Byte]? {
            defer { content = nil }
            return content
        }
    }

    extension HTTP.Sending.Whole.Iterator: Swift.Sendable where Failure: Swift.Sendable {}
    extension HTTP.Sending.Whole.Iterator: Swift.Equatable where Failure: Swift.Equatable {}
    extension HTTP.Sending.Whole.Iterator: Swift.Hashable where Failure: Swift.Hashable {}
#endif
