#if Arguments && Form && JSON
    import Form
    import Form_JSON
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import JSON

    extension HTTP.Header {

        public struct Arguments<Value: HTTP.Header.Record>: Sendable {

            public init(_: Value.Type = Value.self) {}
        }
    }

    extension HTTP.Header.Arguments: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Output = Value

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public var shape: JSON::JSON.Shape {
            guard case .object(let members) = Form::Form.JSON(Value.Values.fields).shape else { return .any }
            return .object(members + Value.prefixes.map { .init(key: $0, shape: .dictionary(.string), isRequired: false) })
        }

        public func parse(_ input: inout Input) throws(Failure) -> Value {
            try parse(json: try JSON::JSON.coder.parse(&input))
        }

        public func parse(json: JSON::JSON) throws(Failure) -> Value {
            var prefixed: [String: [String: String]] = [:]
            for prefix in Value.prefixes where !json[prefix].isNull {
                prefixed[prefix] = try [String: String].coder.parse(json: json[prefix])
            }
            let others = json.object.map { JSON::JSON.object($0.filter { !Value.prefixes.contains($0.key) }.map { ($0.key, $0.value) }) }
            return Value(values: try Form::Form.JSON(Value.Values.fields).parse(json: others ?? json), prefixed: prefixed)
        }

        public func serialize(_ output: borrowing Value, into buffer: inout Buffer) throws(Failure) {
            let output = copy output
            let values = try Form::Form.JSON(Value.Values.fields).json(output.values)
            guard let fields = values.object else { throw .typeMismatch(expected: "an object", got: values.serialize()) }
            var members = fields.map { ($0.key, $0.value) }
            for (prefix, rest) in output.prefixed.sorted(by: { $0.key < $1.key }) where !rest.isEmpty {
                members.append((prefix, try [String: String].coder.json(rest)))
            }
            JSON::JSON.Encode.encode(JSON::JSON.object(members).value, into: &buffer)
        }
    }

    extension HTTP.Header.Arguments: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Header.Arguments: Swift.Hashable where Value: Swift.Hashable {}
#endif
