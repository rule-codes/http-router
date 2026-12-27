public import Coder
public import HTTP
public import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Value<Wrapped: LosslessStringConvertible>: Sendable {

        public let allowed: IETF.RFC.`3986`.ByteSet

        public init(allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment) {
            self.allowed = allowed
        }
    }
}

extension HTTP.Segments.Value: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = [Wrapped]

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> [Wrapped] {
        guard let (path, query) = input.target.remaining, !path.segments.isEmpty else { throw .mismatch }
        var values: [Wrapped] = []
        values.reserveCapacity(path.segments.count)
        for (index, segment) in path.segments.enumerated() {
            guard let value = Wrapped(HTTP.Target.decoded(segment)) else {
                var rest = input
                rest.target = try .relative(Array(path.segments.dropFirst(index)), isAbsolute: path.isAbsolute, query: query)
                throw .refused(.path(of: rest, expected: "\(Wrapped.self)"))
            }
            values.append(value)
        }
        input.target = try .relative([], isAbsolute: path.isAbsolute, query: query)
        return values
    }

    public func serialize(_ output: [Wrapped], into buffer: inout Buffer) throws(Failure) {
        guard !output.isEmpty else { throw .unprintable }
        var segments: [Swift.String] = []
        segments.reserveCapacity(output.count)
        for value in output {
            segments.append(value.description)
        }
        try buffer.target.append(contentsOf: segments, allowing: allowed)
    }
}

extension HTTP.Segments.Value: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Segments.Value: Swift.Hashable where Wrapped: Swift.Hashable {}
