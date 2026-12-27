public import HTTP

extension HTTP.Segments.Except {

    public struct Pattern: Sendable, Hashable {

        public let text: Swift.String

        public init(_ text: Swift.String) {
            self.text = text
        }
    }
}

extension HTTP.Segments.Except.Pattern: ExpressibleByStringLiteral {

    public init(stringLiteral value: Swift.String) {
        self.init(value)
    }
}

extension HTTP.Segments.Except.Pattern {

    func reads(_ segments: [Swift.String]) -> Swift.Bool {
        var rest: Substring? = text[...]
        for segment in segments {
            guard let remaining = rest else { return false }
            let cut = remaining.firstIndex(of: "/")
            let part = cut.map { remaining[..<$0] } ?? remaining
            rest = cut.map { remaining[remaining.index(after: $0)...] }
            let segment = HTTP.Target.decoded(segment)
            guard part.hasPrefix("{}") ? segment.hasSuffix(part.dropFirst(2)) : segment == part else { return false }
        }
        return rest == nil
    }
}
