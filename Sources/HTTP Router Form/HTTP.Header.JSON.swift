#if Form && JSON
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    public import JSON

    extension HTTP.Header {

        public struct JSON<Value: JSON::JSON.Coded & Hashable & Sendable>: Hashable, Sendable {

            public var value: Value

            public init(_ value: Value) {
                self.value = value
            }
        }
    }

    extension HTTP.Header.JSON: Form::Form.Coded {

        public static var fields: some Form::Form.Coding<Self> {
            Map.Coder(
                upstream: Swift.String.fields,
                forward: { (text: consuming Swift.String) throws(Form::Form.Error) in
                    let text = text
                    do throws(JSON::JSON.Error) {
                        return Self(try Value(jsonString: text))
                    } catch {
                        throw .invalid(path: [], value: text, expected: "\(Value.self)")
                    }
                },
                backward: { (header: borrowing Self) throws(Form::Form.Error) in
                    do throws(JSON::JSON.Error) {
                        let json = try Value.coder.json(header.value)
                        return Swift.String(decoding: JSON::JSON.Encode.encode(json.value, options: .init(escapeNonASCII: true)), as: UTF8.self)
                    } catch {
                        throw .invalid(path: [], value: "\(Value.self)", expected: "a value that JSON can state")
                    }
                }
            )
        }
    }
#endif
