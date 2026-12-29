#if Form
    import Form
    public import HTTP
    public import HTTP_Router
    import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Segments.Template {

        // UNFROZEN: the kinds of part a path has, which may gain the rest of a path.
        public enum Part: Sendable, Hashable {

            case segment(Swift.String)

            case field(Swift.String, segments: Swift.Int = 1, ending: Swift.String = "")
        }
    }

    extension HTTP.Segments.Template.Part: ExpressibleByStringLiteral {

        public init(stringLiteral value: Swift.String) {
            self = .segment(value)
        }
    }

    extension HTTP.Segments.Template.Part {

        func read(from request: inout HTTP.Router.Request, into pairs: inout [Form::Form.Pair]) throws(HTTP.Router.Error) {
            switch self {
            case .segment(let text):
                try HTTP.Segments([text]).parse(&request)

            case .field(let name, let segments, let ending):
                guard segments > 0 else { throw .mismatch }
                var read: [Swift.String] = []
                for place in 0..<segments {
                    let last = place + 1 == segments
                    let segment = try HTTP.Segment.Value<Swift.String>(ending: last ? ending : "").parse(&request)
                    guard !segment.isEmpty, !segment.contains("/") else { throw .mismatch }
                    read.append(segment)
                }
                pairs.append(.init(name, read.joined(separator: "/")))
            }
        }

        func write(_ pairs: [Form::Form.Pair], into request: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            switch self {
            case .segment(let text):
                try HTTP.Segments([text]).serialize((), into: &request)

            case .field(let name, let segments, let ending):
                let texts = (pairs.first { $0.name == name }?.value ?? "").split(separator: "/", omittingEmptySubsequences: false)
                guard texts.count == segments, texts.allSatisfy({ !$0.isEmpty }) else { throw .unprintable }
                for (place, text) in texts.enumerated() {
                    let last = place + 1 == segments
                    try HTTP.Segment.Value<Swift.String>(ending: last ? ending : "").serialize(Swift.String(text), into: &request)
                }
            }
        }
    }
#endif
