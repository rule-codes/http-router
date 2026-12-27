public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Except: Sendable, Hashable {

        public let paths: [Pattern]

        public init(_ paths: Pattern...) {
            self.paths = paths
        }
    }
}

extension HTTP.Segments.Except: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        guard let segments = input.target.remaining?.path.segments else { return }
        for path in paths where path.reads(segments) {
            throw .mismatch
        }
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {}
}
