#if Arguments && Form && JSON
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Reply
    public import JSON

    extension HTTP.Reply {

        public struct Named<Output>: Sendable {

            let reading: @Sendable (String, JSON::JSON) throws(JSON::JSON.Error) -> Output?

            let writing: @Sendable (Output) throws(JSON::JSON.Error) -> (String, JSON::JSON)

            public init(
                reading: @escaping @Sendable (String, JSON::JSON) throws(JSON::JSON.Error) -> Output?,
                writing: @escaping @Sendable (Output) throws(JSON::JSON.Error) -> (String, JSON::JSON)
            ) {
                self.reading = reading
                self.writing = writing
            }
        }
    }

    extension HTTP.Reply.Named: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public func parse(_ input: inout Input) throws(Failure) -> Output {
            let json = try JSON::JSON.coder.parse(&input)
            guard let members = json.object, members.count == 1, let member = members.first, let output = try reading(member.key, member.value) else {
                throw .typeMismatch(expected: "\(Output.self) under the name of its case", got: json.serialize())
            }
            return output
        }

        public func serialize(_ output: borrowing Output, into buffer: inout Buffer) throws(Failure) {
            JSON::JSON.Encode.encode(JSON::JSON.object([try writing(copy output)]).value, into: &buffer)
        }
    }
#endif
