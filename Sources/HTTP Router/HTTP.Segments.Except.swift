public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Except: Sendable, Hashable {

        public let paths: [Swift.String]

        public init(_ paths: Swift.String...) {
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
        for path in paths where Self.reads(path, segments) {
            throw .mismatch
        }
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {}

    private static func reads(_ path: Swift.String, _ segments: [Swift.String]) -> Swift.Bool {
        var rest: Substring? = path[...]
        for segment in segments {
            guard let text = rest else { return false }
            let cut = text.firstIndex(of: "/")
            let part = text[..<(cut ?? text.endIndex)]
            rest = cut.map { text[text.index(after: $0)...] }
            let segment = HTTP.Target.decoded(segment)
            guard part.hasPrefix("{}") ? segment.hasSuffix(part.dropFirst(2)) : segment == part else { return false }
        }
        return rest == nil
    }
}
