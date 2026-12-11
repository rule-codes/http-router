public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP {

    public struct Segments: Sendable, Hashable {

        public let values: [Swift.String]

        public init(_ segments: Swift.String) {
            self.values = segments.split(separator: "/").map(Swift.String.init)
        }
    }
}

extension HTTP.Segments: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        var target = input.target
        for value in values {
            guard try target.segment() == value else {
                throw .mismatch
            }
            try target.drop()
        }
        input.target = target
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        for value in values {
            try buffer.target.append(value)
        }
    }
}
