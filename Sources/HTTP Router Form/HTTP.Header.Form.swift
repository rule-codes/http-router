#if Form
    public import Coder
    import Form
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Header {

        public struct Form<Message: HTTP.Message.`Protocol`, Value: HTTP.Header.Record>: Sendable {

            public init() {}
        }

        public static func record<Value: HTTP.Header.Record>(_: Value.Type) -> HTTP.Header.Form<HTTP.Router.Request, Value> {
            .init()
        }

        public static func reply<Value: HTTP.Header.Record>(_: Value.Type) -> HTTP.Header.Form<HTTP.Router.Response, Value> {
            .init()
        }
    }

    extension HTTP.Header.Form {

        private static func declared(_ name: Swift.String) -> Swift.String? {
            let folded = name.lowercased()
            return Value.names.first { $0.lowercased() == folded }
        }

        private static func prefix(of name: Swift.String) -> Swift.String? {
            let folded = name.lowercased()
            return Value.prefixes.lazy
                .filter { folded.utf8.count > $0.utf8.count && folded.hasPrefix($0.lowercased()) }
                .max { $0.utf8.count < $1.utf8.count }
        }
    }

    extension HTTP.Header.Form: Parsing, Serializing, Coding {

        public typealias Input = Message

        public typealias Output = Value

        public typealias Buffer = Message

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Value {
            var pairs: [Form::Form.Pair] = []
            var prefixed: [Swift.String: [Swift.String: Swift.String]] = [:]
            var taken: [HTTP.Field.Name] = []
            for field in input.headers {
                let name = field.name.description
                if let declared = Self.declared(name) {
                    if Value.lists.contains(declared) {
                        for item in field.value.text.split(separator: ",") {
                            var item = item.drop { $0 == " " || $0 == "\t" }
                            while item.last == " " || item.last == "\t" { item = item.dropLast() }
                            pairs.append(Form::Form.Pair(declared, Swift.String(item)))
                        }
                    } else if let index = pairs.firstIndex(where: { $0.name == declared }) {
                        pairs[index] = Form::Form.Pair(declared, "\(pairs[index].value), \(field.value.text)")
                    } else {
                        pairs.append(Form::Form.Pair(declared, field.value.text))
                    }
                } else if let prefix = Self.prefix(of: name) {
                    let rest = Swift.String(name.dropFirst(prefix.count))
                    let held = prefixed[prefix, default: [:]][rest]
                    prefixed[prefix, default: [:]][rest] = held.map { "\($0), \(field.value.text)" } ?? field.value.text
                } else {
                    continue
                }
                taken.append(field.name)
            }
            let values: Value.Values
            do throws(Form::Form.Error) {
                var node = try Form::Form.Node(pairs)
                values = try Value.Values.fields.parse(&node)
            } catch {
                guard Message.self == HTTP.Router.Request.self else { throw .mismatch }
                throw .refused(error.refusal(.header(error.name(within: nil)), expected: "\(Value.self)"))
            }
            for name in taken {
                input.headers.remove(name)
            }
            return Value(values: values, prefixed: prefixed)
        }

        public func serialize(_ output: Value, into buffer: inout Buffer) throws(Failure) {
            let pairs: [Form::Form.Pair]
            do throws(Form::Form.Error) {
                var node = Form::Form.Node.empty
                try Value.Values.fields.serialize(output.values, into: &node)
                pairs = node.pairs
            } catch {
                throw .unprintable
            }
            var fields: [(Swift.String, Swift.String)] = []
            for pair in pairs {
                if Value.lists.contains(pair.name), let index = fields.firstIndex(where: { $0.0 == pair.name }) {
                    fields[index].1 += ",\(pair.value)"
                } else {
                    fields.append((pair.name, pair.value))
                }
            }
            for (prefix, rest) in output.prefixed.sorted(by: { $0.key < $1.key }) {
                for (suffix, value) in rest.sorted(by: { $0.key < $1.key }) {
                    let name = prefix + suffix
                    guard Self.declared(name) == nil, Self.prefix(of: name) == prefix else { throw .unprintable }
                    fields.append((name, value))
                }
            }
            var written: [HTTP.Field] = []
            for (name, value) in fields {
                do {
                    written.append(HTTP.Field(name: try HTTP.Field.Name(name), value: try HTTP.Field.Value(value)))
                } catch {
                    throw .unprintable
                }
            }
            for field in written {
                buffer.headers.remove(field.name)
            }
            for field in written {
                buffer.headers.append(field)
            }
        }
    }

    extension HTTP.Header.Form: Swift.Equatable where Message: Swift.Equatable, Value: Swift.Equatable {}
    extension HTTP.Header.Form: Swift.Hashable where Message: Swift.Hashable, Value: Swift.Hashable {}
#endif
