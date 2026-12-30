#if JSON && Interface
    public import HTTP
    public import JSON

    extension HTTP {

        public protocol Explanation: JSON::JSON.Coded, Swift.Hashable, Sendable {

            var code: Swift.String? { get }

            var reason: Swift.String? { get }

            init(code: Swift.String?, reason: Swift.String?)
        }
    }
#endif
