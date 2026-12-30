#if Arguments && Form && JSON && Multipart
    import Form
    import Form_JSON
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Multipart
    public import JSON

    extension HTTP.Body.Multipart {

        public struct Arguments<Value: HTTP.Body.Multipart.Upload>: Sendable {

            public init(_: Value.Type = Value.self) {}
        }
    }

    extension HTTP.Body.Multipart.Arguments: JSON::JSON.Coding {

        public typealias Input = JSON::JSON.Span.Stream

        public typealias Output = Value

        public typealias Buffer = [UInt8]

        public typealias Failure = JSON::JSON.Error

        public var shape: JSON::JSON.Shape { Form::Form.JSON(Value.Values.fields).shape }

        public func shape(in trail: inout JSON::JSON.Shape.Trail) -> JSON::JSON.Shape {
            Form::Form.JSON(Value.Values.fields).shape(in: &trail)
        }

        public func parse(_ input: inout Input) throws(Failure) -> Value {
            try parse(json: try JSON::JSON.coder.parse(&input))
        }

        public func parse(json: JSON::JSON) throws(Failure) -> Value {
            guard let value = Value(values: try Form::Form.JSON(Value.Values.fields).parse(json: json), files: [:]) else {
                throw .typeMismatch(expected: "\(Value.self)", got: "arguments without its file")
            }
            return value
        }

        public func serialize(_ output: borrowing Value, into buffer: inout Buffer) throws(Failure) {
            let output = copy output
            guard output.files.isEmpty else { throw .typeMismatch(expected: "a value without files", got: "\(Value.self)") }
            try Form::Form.JSON(Value.Values.fields).serialize(output.values, into: &buffer)
        }
    }

    extension HTTP.Body.Multipart.Arguments: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Multipart.Arguments: Swift.Hashable where Value: Swift.Hashable {}
#endif
