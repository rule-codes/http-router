public import HTTP
import IETF_RFC_3986
import IETF_RFC_9110

extension HTTP.Router {

    public struct Refusal: Sendable, Hashable {

        public var place: Place { didSet { isPlaced = true } }

        public let expected: Swift.String

        public let reason: Swift.String?

        package var isPlaced: Swift.Bool

        public init(_ place: Place, expected: Swift.String, reason: Swift.String? = nil) {
            self.place = place
            self.expected = expected
            self.reason = reason
            self.isPlaced = true
        }
    }
}

extension HTTP.Router.Refusal {

    public static func == (lhs: Self, rhs: Self) -> Swift.Bool {
        lhs.place == rhs.place && lhs.expected == rhs.expected && lhs.reason == rhs.reason
    }

    public func hash(into hasher: inout Swift.Hasher) {
        hasher.combine(place)
        hasher.combine(expected)
        hasher.combine(reason)
    }

    package static func path(
        of request: HTTP.Router.Request,
        expected: Swift.String,
        reason: Swift.String? = nil
    ) -> Self {
        var refusal = Self(.path(request.target.remaining?.path.segments.count ?? 0), expected: expected, reason: reason)
        refusal.isPlaced = false
        return refusal
    }

    package func placed(in request: HTTP.Router.Request) -> Self {
        guard !isPlaced, case .path(let left) = place else { return self }
        var refusal = self
        refusal.place = .path((request.target.remaining?.path.segments.count ?? left) &- left &+ 1)
        return refusal
    }
}

extension HTTP.Router.Refusal: Swift.CustomStringConvertible {

    public var description: Swift.String {
        let place =
            switch self.place {
            case .path(let part): "path part \(part)"
            case .query(let name): "query \(name)"
            case .header(let name): "header \(name)"
            }
        guard let reason else { return "\(place): expected \(expected)" }
        return "\(place): expected \(expected) (\(reason))"
    }
}
