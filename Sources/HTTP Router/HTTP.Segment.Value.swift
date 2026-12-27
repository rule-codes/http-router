public import Coder
public import HTTP
public import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segment {

    public struct Value<Wrapped: LosslessStringConvertible>: Sendable {

        public let allowed: IETF.RFC.`3986`.ByteSet

        public let ending: Swift.String

        public let after: Swift.String

        public init(
            after: Swift.String = "",
            allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment,
            ending: Swift.String = ""
        ) {
            self.after = after
            self.allowed = allowed
            self.ending = ending
        }
    }
}

extension HTTP.Segment.Value: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        var read = input
        if !after.isEmpty {
            guard try read.target.segment() == after else { throw .mismatch }
            try read.target.drop()
        }
        let segment = try read.target.segment()
        guard segment.hasSuffix(ending) else {
            throw .mismatch
        }
        guard let value = Wrapped(Swift.String(segment.dropLast(ending.count))) else {
            throw .refused(.path(of: read, expected: "\(Wrapped.self)"))
        }
        try read.target.drop()
        input = read
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        let text = output.description + ending
        guard !text.isEmpty else { throw .unprintable }
        if !after.isEmpty { try buffer.target.append(contentsOf: [after]) }
        try buffer.target.append(text, allowing: allowed)
    }
}

extension HTTP.Segment.Value: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Segment.Value: Swift.Hashable where Wrapped: Swift.Hashable {}
