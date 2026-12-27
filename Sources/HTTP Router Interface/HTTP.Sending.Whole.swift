#if Interface
    public import Byte
    public import HTTP

    extension HTTP.Sending where Failure == Never {

        public struct Whole: Sendable {

            public let content: [Byte]?

            public init(_ content: [Byte]?) {
                self.content = content
            }
        }
    }

    extension HTTP.Sending.Whole: AsyncSequence {

        public typealias Element = [Byte]

        public typealias Failure = Never

        public typealias AsyncIterator = Iterator

        public func makeAsyncIterator() -> Iterator {
            Iterator(content)
        }
    }

    extension HTTP.Sending.Whole: Swift.Equatable where Failure: Swift.Equatable {}
    extension HTTP.Sending.Whole: Swift.Hashable where Failure: Swift.Hashable {}
#endif
