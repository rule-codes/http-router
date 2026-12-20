public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP {

    public struct Segments: Sendable, Hashable {

        public let values: [Swift.String]

        public init(_ values: [Swift.String]) {
            self.values = values
        }

        public init(_ segments: Swift.String) {
            var values: [Swift.String] = []
            values.reserveCapacity(segments.utf8.reduce(1) { $1 == UInt8(ascii: "/") ? $0 + 1 : $0 })
            var start = segments.startIndex
            var index = start
            while index < segments.endIndex {
                if segments[index] == "/" {
                    if start < index { values.append(Swift.String(segments[start..<index])) }
                    start = segments.index(after: index)
                }
                index = segments.index(after: index)
            }
            if start < segments.endIndex { values.append(Swift.String(segments[start...])) }
            self.values = values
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
