#if JSON
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import JSON

    extension HTTP.Body.JSON {

        public struct Marked {

            public let coder: Value

            public let name: Swift.String

            public let mark: JSON::JSON

            public init(_ coder: Value, marking name: Swift.String, as mark: JSON::JSON) {
                self.coder = coder
                self.name = name
                self.mark = mark
            }
        }
    }

    extension HTTP.Body.JSON.Marked: Sendable where Value: Sendable {}

    extension HTTP.Body.JSON.Marked: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Output = Value.Output

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public typealias Body = Never

        public func parse(_ input: inout JSON::JSON.Span.Stream) throws(JSON::JSON.Error) -> Value.Output {
            let json = try JSON::JSON.coder.parse(&input)
            guard let members = json.object else { return try coder.parse(json: json) }
            let held = json[name]
            guard held.isNull || held == mark else {
                throw .typeMismatch(expected: "\(name): \(mark.serialize())", got: held.serialize())
            }
            return try coder.parse(json: .object(members.filter { $0.key != name }.map { ($0.key, $0.value) }))
        }

        public func serialize(_ output: borrowing Value.Output, into buffer: inout [UInt8]) throws(JSON::JSON.Error) {
            guard let members = try coder.json(output).object else {
                throw .typeMismatch(expected: "an object", got: "another value")
            }
            let marked = members.filter { $0.key != name }.map { ($0.key, $0.value) } + [(name, mark)]
            try JSON::JSON.coder.serialize(.object(marked), into: &buffer)
        }
    }

    extension HTTP.Body {

        public static func json<Value: JSON::JSON.Coded>(
            _: Value.Type,
            marking name: Swift.String,
            as mark: JSON::JSON
        ) -> HTTP.Body.Coded<HTTP.Body.JSON<HTTP.Body.JSON<Value.Codec>.Marked>> {
            .init(.init(.init(Value.coder, marking: name, as: mark)))
        }

        public static func json<Value: JSON::JSON.Coded>(
            _: Value.Type,
            type: StaticString,
            subtype: StaticString,
            marking name: Swift.String,
            as mark: JSON::JSON
        ) -> HTTP.Body.Coded<HTTP.Body.JSON<HTTP.Body.JSON<Value.Codec>.Marked>> {
            .init(.init(.init(Value.coder, marking: name, as: mark), type: type, subtype: subtype))
        }
    }

    extension HTTP.Body.JSON.Marked: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.JSON.Marked: Swift.Hashable where Value: Swift.Hashable {}
#endif
