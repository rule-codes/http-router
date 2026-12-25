#if Form && Interface
    public import Form
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Operation

    extension HTTP {

        public protocol Queried: HTTP.Routed
        where
            Input: Operation::Operation.Unary,
            Input.Field: Form::Form.Coded,
            Input.Parameters == (Void, Input.Field)
        {

            static var allowed: IETF.RFC.`3986`.ByteSet { get }
        }
    }

    extension HTTP.Queried {

        public static var allowed: IETF.RFC.`3986`.ByteSet { .queryComponent }

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            method
            segments
            HTTP.Query.form(Input.Field.self, allowing: allowed)
        }

        public static func address(_ field: Input.Field) -> Swift.String {
            do throws(HTTP.Router.Error) {
                return try route.request(for: Input(parameters: ((), field))).target.reference ?? address
            } catch {
                return address
            }
        }

        public static func addressed(_ request: HTTP.Router.Request) -> Swift.Bool {
            var attempt = request
            do throws(HTTP.Router.Error) {
                _ = try route.parse(&attempt)
                return true
            } catch {
                return false
            }
        }
    }
#endif
