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
            values.reserveCapacity(segments.utf8.reduce(1) { $1 == UInt8(ascii: "/") ? $0 &+ 1 : $0 })
            var rest = segments[...]
            while !rest.isEmpty {
                let value = rest.prefix { $0 != "/" }
                if !value.isEmpty { values.append(Swift.String(value)) }
                rest = rest.drop { $0 != "/" }.dropFirst()
            }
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
        try buffer.target.append(contentsOf: values)
    }
}
