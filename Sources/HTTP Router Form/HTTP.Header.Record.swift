#if Form
    public import Form
    public import HTTP
    public import HTTP_Router

    extension HTTP.Header {

        public protocol Record: Sendable {

            associatedtype Values: Form::Form.Coded

            static var names: [Swift.String] { get }

            static var lists: [Swift.String] { get }

            static var prefixes: [Swift.String] { get }

            init(values: Values, prefixed: [Swift.String: [Swift.String: Swift.String]])

            var values: Values { get }

            var prefixed: [Swift.String: [Swift.String: Swift.String]] { get }
        }
    }
#endif
