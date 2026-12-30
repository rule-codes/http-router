#if Form && Interface
    import Coder
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Route {

        struct Placed<Payload: Form::Form.Coding> where Payload.Output == Value {

            let method: HTTP.Method.Exact

            let paths: [HTTP.Segments.Template]

            let payload: Payload

            let fields: Set<Swift.String>

            let names: [(field: Swift.String, query: Swift.String)]

            let allowed: IETF.RFC.`3986`.ByteSet

            let admits: (Swift.String, Swift.String) -> Swift.Bool

            init(
                _ payload: Payload,
                method: HTTP.Method,
                paths: [HTTP.Segments.Template],
                names: [Swift.String: Swift.String],
                allowing allowed: IETF.RFC.`3986`.ByteSet,
                admitting admits: @escaping (Swift.String, Swift.String) -> Swift.Bool
            ) {
                self.method = .init(method)
                self.paths = paths
                self.payload = payload
                self.allowed = allowed
                self.admits = admits
                let placed = Set(paths.flatMap { $0.fields })
                let fields = Self.fields(of: payload.shape)
                precondition(placed.isSubset(of: fields) && names.keys.allSatisfy(fields.contains), "a path or a query names a field the input does not have")
                self.fields = Set(fields)
                self.names = fields.filter { !placed.contains($0) }.map { ($0, names[$0] ?? $0) }
            }
        }
    }

    extension HTTP.Route.Placed {

        static func fields(of shape: Form::Form.Shape) -> [Swift.String] {
            guard case .record(let members) = shape.unnamed else { return [] }
            return members.compactMap { member in
                guard case .named(let name) = member.place else { return nil }
                return name
            }
        }

        func asked(_ request: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> [Form::Form.Pair] {
            var pairs: [Form::Form.Pair] = []
            for (field, query) in names {
                for pair in try HTTP.Query.Pairs(named: query).parse(&request) where !pair.value.isEmpty {
                    guard admits(pair.value, field) else { throw .refused(.init(.query(query), expected: "\(Value.self)", reason: "not admitted")) }
                    pairs.append(.init(field + pair.name.dropFirst(query.count), pair.value))
                }
            }
            return pairs
        }

        func read(_ pairs: [Form::Form.Pair]) throws(HTTP.Router.Error) -> Value {
            do throws(Form::Form.Error) {
                return try payload.parse(pairs)
            } catch {
                let name = error.names.first ?? ""
                let query = names.first { $0.field == name }?.query ?? name
                throw .refused(error.refusal(.query(query), expected: "\(Value.self)"))
            }
        }
    }

    extension HTTP.Route.Placed: Parsing, Serializing, Coding {

        typealias Input = HTTP.Router.Request

        typealias Output = Value

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Value {
            try method.parse(&input)
            var first = HTTP.Router.Error.mismatch
            for path in paths {
                var attempt = input
                do throws(HTTP.Router.Error) {
                    var pairs: [Form::Form.Pair] = []
                    for part in path.parts { try part.read(from: &attempt, into: &pairs) }
                    try HTTP.Segment.End().parse(&attempt)
                    let value = try read(pairs + asked(&attempt))
                    input = attempt
                    return value
                } catch {
                    first = error.after(first)
                }
            }
            throw first
        }

        borrowing func serialize(_ output: borrowing Value, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            try method.serialize((), into: &buffer)
            let pairs: [Form::Form.Pair]
            do throws(Form::Form.Error) {
                pairs = try payload.pairs(copy output)
            } catch {
                throw .unprintable
            }
            let written = Dictionary(grouping: pairs) { Swift.String($0.name.prefix { $0 != "[" }) }
            let given = Set(paths.flatMap { $0.fields }).intersection(written.keys)
            guard
                let path = paths.first(where: { Set($0.fields) == given }),
                written.keys.allSatisfy(fields.contains)
            else { throw .unprintable }
            for part in path.parts { try part.write(pairs, into: &buffer) }
            if buffer.target == .asterisk { try HTTP.Segment.End().serialize((), into: &buffer) }
            for (field, query) in names {
                try HTTP.Query.Pairs(named: query).serialize(
                    (written[field] ?? []).map { .init(query + $0.name.dropFirst(field.count), $0.value) },
                    into: &buffer,
                    allowing: allowed
                )
            }
        }
    }
#endif
