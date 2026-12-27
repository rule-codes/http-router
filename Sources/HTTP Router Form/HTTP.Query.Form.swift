#if Form
    public import Cardinal
    public import Coder
    public import Form
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Query {

        public struct Form<Value: Form::Form.Coding> {

            public let name: Swift.String?

            public let coder: Value

            public let allowed: IETF.RFC.`3986`.ByteSet

            private var minimums: [(least: Cardinal, list: Swift.String, count: @Sendable (Value.Output) -> Swift.Int?)] = []

            public init(_ name: Swift.String? = nil, _ coder: Value, allowing allowed: IETF.RFC.`3986`.ByteSet = .queryComponent) {
                self.name = name
                self.coder = coder
                self.allowed = allowed
            }
        }
    }

    extension HTTP.Query.Form: Sendable where Value: Sendable {}

    extension HTTP.Query.Form: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = Value.Output

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Value.Output {
            let pairs = try HTTP.Query.Pairs(named: name).parse(&input)
            do throws(Form::Form.Error) {
                var node = try Form::Form.Node(pairs.map { Form::Form.Pair($0.name, $0.value) })
                if let name {
                    node = node[name]
                }
                return try coder.parse(&node)
            } catch {
                throw .refused(error.refusal(.query(error.name(within: name)), expected: "\(Value.Output.self)"))
            }
        }

        public func serialize(_ output: Value.Output, into buffer: inout Buffer) throws(Failure) {
            for minimum in minimums {
                if let count = minimum.count(output), count < Int(clamping: minimum.least) {
                    let place = HTTP.Router.Refusal.Place.query(name.map { "\($0)[\(minimum.list)]" } ?? minimum.list)
                    throw .refused(.init(place, expected: "a list of at least \(minimum.least)", reason: "too few"))
                }
            }
            let pairs: [Form::Form.Pair]
            do throws(Form::Form.Error) {
                var node = Form::Form.Node.empty
                try coder.serialize(output, into: &node)
                if let name, node != .empty {
                    node = .members([.init(key: name, node: node)])
                }
                pairs = node.pairs
            } catch {
                throw .unprintable
            }
            try HTTP.Query.Pairs(named: name).serialize(pairs.map { .init($0.name, $0.value) }, into: &buffer, allowing: allowed)
        }
    }

    extension HTTP.Query.Form {

        public consuming func minimum(
            _ least: Cardinal,
            _ list: Swift.String,
            count: @escaping @Sendable (Value.Output) -> Swift.Int?
        ) -> Self {
            var form = self
            if form.minimums.isEmpty { form.minimums.reserveCapacity(16) }
            form.minimums.append((least, list, count))
            return form
        }
    }

    extension HTTP.Query {

        public static func form<Value: Form::Form.Coded>(
            _: Value.Type,
            allowing allowed: IETF.RFC.`3986`.ByteSet = .queryComponent
        ) -> HTTP.Query.Form<Value.Fields> {
            .init(nil, Value.fields, allowing: allowed)
        }

        public static func form<Value: Form::Form.Coded>(
            _ name: Swift.String,
            _: Value.Type
        ) -> HTTP.Query.Form<Value.Fields> {
            .init(name, Value.fields)
        }
    }
#endif
