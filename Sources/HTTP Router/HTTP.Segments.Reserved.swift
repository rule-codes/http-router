public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Reserved<Wrapped: LosslessStringConvertible>: Sendable {

        public let following: UInt

        public let ending: Swift.String

        public init(following: UInt = 0, ending: Swift.String = "") {
            self.following = following
            self.ending = ending
        }
    }
}

extension HTTP.Segments.Reserved: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        guard let (path, query) = input.target.remaining, path.segments.count > following else { throw .mismatch }
        let following = Int(following)
        var text = ""
        for (index, segment) in path.segments.dropLast(following).enumerated() {
            if index > 0 { text += "/" }
            text += HTTP.Target.decoded(segment)
        }
        guard text.hasSuffix(ending) else {
            throw .mismatch
        }
        guard let value = Wrapped(Swift.String(text.dropLast(ending.count))) else {
            throw .refused(.path(of: input, expected: "\(Wrapped.self)"))
        }
        input.target = try .relative(Array(path.segments.suffix(following)), isAbsolute: path.isAbsolute, query: query)
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        let text = output.description + ending
        guard !text.isEmpty else { throw .unprintable }
        try buffer.target.append(
            contentsOf: text.split(separator: "/", omittingEmptySubsequences: false).map(Swift.String.init),
            allowing: .pathSegment
        )
    }
}

extension HTTP.Segments.Reserved: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Segments.Reserved: Swift.Hashable where Wrapped: Swift.Hashable {}
