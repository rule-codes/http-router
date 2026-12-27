#if Form && Interface
    public import Form
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Operation

    extension HTTP {

        public protocol Queried: HTTP.Routed {

            static var allowed: IETF.RFC.`3986`.ByteSet { get }

            static var paths: [HTTP.Segments.Template] { get }

            static var names: [Swift.String: Swift.String] { get }

            static func admits(_ value: Swift.String, for field: Swift.String) -> Swift.Bool
        }
    }

    extension HTTP.Queried {

        public static var allowed: IETF.RFC.`3986`.ByteSet { .queryComponent }

        public static var paths: [HTTP.Segments.Template] { [.init(segments)] }

        public static var names: [Swift.String: Swift.String] { [:] }

        public static func admits(_ value: Swift.String, for field: Swift.String) -> Swift.Bool { true }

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

    extension HTTP.Queried
    where
        Input: Operation::Operation.Unary,
        Input.Field: Form::Form.Coded,
        Input.Parameters == (Void, Input.Field)
    {

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            method
            segments
            HTTP.Query.form(Input.Field.self, allowing: allowed)
        }

        public static func address(_ field: Input.Field) -> Swift.String {
            let target: HTTP.Target
            do throws(HTTP.Router.Error) {
                target = try route.target(for: Input(parameters: ((), field)))
            } catch {
                target = .asterisk
            }
            return target.reference ?? address
        }
    }
#endif
