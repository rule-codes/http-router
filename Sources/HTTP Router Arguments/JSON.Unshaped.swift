#if Arguments && Form && JSON
    public import JSON

    extension JSON {

        public struct Unshaped<Wrapped: JSON::JSON.Coding> {

            public let wrapped: Wrapped

            public init(_ wrapped: Wrapped) {
                self.wrapped = wrapped
            }
        }
    }

    extension JSON.Unshaped: Sendable where Wrapped: Sendable {}

    extension JSON.Unshaped: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Output = Wrapped.Output

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public func parse(_ input: inout Input) throws(Failure) -> Wrapped.Output { try wrapped.parse(&input) }

        public func serialize(_ output: borrowing Wrapped.Output, into buffer: inout Buffer) throws(Failure) {
            try wrapped.serialize(output, into: &buffer)
        }
    }
#endif
