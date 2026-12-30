#if Form
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Segment {

        public struct Form<Value: Form::Form.Coding> {

            public let coder: Value

            public let allowed: IETF.RFC.`3986`.ByteSet

            public init(_ coder: Value, allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment) {
                self.coder = coder
                self.allowed = allowed
            }
        }
    }

    extension HTTP.Segment.Form: Sendable where Value: Sendable {}

    extension HTTP.Segment.Form: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Value.Output

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Value.Output {
            var request = input
            let text = try HTTP.Segment.Value<Swift.String>(allowing: allowed).parse(&request)
            var node = Form::Form.Node.value(text)
            let output: Value.Output
            do throws(Form::Form.Error) {
                output = try coder.parse(&node)
            } catch {
                let refusal = error.refusal(.path(0), expected: "\(Value.Output.self)")
                throw .refused(.path(of: input, expected: refusal.expected, reason: refusal.reason))
            }
            input = request
            return output
        }

        public func serialize(_ output: Value.Output, into buffer: inout Buffer) throws(Failure) {
            var node = Form::Form.Node.empty
            do throws(Form::Form.Error) {
                try coder.serialize(output, into: &node)
            } catch {
                throw .unprintable
            }
            guard case .value(let text) = node else { throw .unprintable }
            try HTTP.Segment.Value<Swift.String>(allowing: allowed).serialize(text, into: &buffer)
        }
    }

    extension HTTP.Segment {

        public static func form<Value: Form::Form.Coded>(
            _: Value.Type,
            allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment
        ) -> HTTP.Segment.Form<Value.Fields> {
            .init(Value.fields, allowing: allowed)
        }
    }

    extension HTTP.Segment.Form: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Segment.Form: Swift.Hashable where Value: Swift.Hashable {}
#endif
