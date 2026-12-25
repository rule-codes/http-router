#if Form
    import Form
    import HTTP
    import HTTP_Router

    extension Form::Form.Error {

        var names: [Swift.String] {
            switch self {
            case .missing(let path), .shape(let path, _): path
            case .invalid(let path, _, _): path
            case .repeated(let name): [name]
            }
        }

        func name(within outer: Swift.String?) -> Swift.String {
            let parts = (outer.map { [$0] } ?? []) + names
            guard let first = parts.first else { return "" }
            return parts.dropFirst().reduce(first) { "\($0)[\($1)]" }
        }

        func refusal(_ place: HTTP.Router.Refusal.Place, expected: Swift.String) -> HTTP.Router.Refusal {
            switch self {
            case .missing: .init(place, expected: expected, reason: "missing")
            case .invalid(_, _, let wanted): .init(place, expected: wanted, reason: "invalid value")
            case .shape(_, let wanted): .init(place, expected: wanted, reason: "wrong shape")
            case .repeated: .init(place, expected: expected, reason: "repeated")
            }
        }
    }
#endif
