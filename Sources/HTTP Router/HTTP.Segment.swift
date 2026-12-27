public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP {

    public struct Segment: Sendable, Hashable {

        public let value: Swift.String

        public init(_ value: Swift.String) {
            self.value = value
        }
    }
}

extension HTTP.Segment: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) {
        guard try input.target.segment() == value else {
            throw .mismatch
        }
        try input.target.drop()
    }

    public func serialize(_ output: Void, into buffer: inout Buffer) throws(Failure) {
        try buffer.target.append(value)
    }
}

extension HTTP.Target {

    var remaining: (path: IETF.RFC.`3986`.URI.Path, query: IETF.RFC.`3986`.URI.Query?)? {
        switch self {
        case .origin(let path, let query):
            return (path, query)

        case .resource(let uri):
            guard let path else { return nil }
            return (path, uri.query)

        case .authority, .asterisk:
            return nil
        }
    }

    var written: (path: IETF.RFC.`3986`.URI.Path, query: IETF.RFC.`3986`.URI.Query?) {
        if let remaining { remaining } else { ([], nil) }
    }

    var relative: Swift.String {
        let (path, query) = written
        return query.map { "\(path)?\($0)" } ?? path.description
    }

    mutating func append(
        query added: some Swift.Collection<HTTP.Query.Pair>,
        allowing allowed: IETF.RFC.`3986`.ByteSet = .queryComponent
    ) throws(HTTP.Router.Error) {
        let (path, query) = written
        var text = query?.string ?? ""
        text.reserveCapacity(added.reduce(text.utf8.count) { $0 &+ $1.name.utf8.count &+ $1.value.utf8.count &+ 2 })
        for pair in added {
            if !text.isEmpty { text += "&" }
            text += Self.encoded(query: pair.name, allowing: .queryComponent)
            text += "="
            text += Self.encoded(query: pair.value, allowing: allowed)
        }
        let appended: IETF.RFC.`3986`.URI.Query
        do throws(IETF.RFC.`3986`.URI.Query.Error) {
            appended = try IETF.RFC.`3986`.URI.Query(text)
        } catch {
            throw .unprintable
        }
        self = try .relative(path.segments, isAbsolute: path.isAbsolute, query: appended)
    }

    static func isDots(_ segment: Swift.String) -> Bool { segment == "." || segment == ".." }

    func segment() throws(HTTP.Router.Error) -> Swift.String {
        guard let segment = remaining?.path.firstSegment else {
            throw .mismatch
        }
        return Self.decoded(segment)
    }

    mutating func drop() throws(HTTP.Router.Error) {
        let (path, query) = written
        self = try .relative(Array(path.segments.dropFirst()), isAbsolute: path.isAbsolute, query: query)
    }

    mutating func append(
        _ segment: Swift.String,
        allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment
    ) throws(HTTP.Router.Error) {
        guard !Self.isDots(segment) else { throw .unprintable }
        let (path, query) = written
        let encoded = Self.encoded(segment, allowing: allowed)
        self = try .relative(path.segments + [encoded], isAbsolute: true, query: query)
    }

    mutating func append(
        contentsOf added: consuming [Swift.String],
        allowing allowed: IETF.RFC.`3986`.ByteSet = .pathSegment
    ) throws(HTTP.Router.Error) {
        guard !added.isEmpty else { return }
        guard !added.contains(where: Self.isDots) else { throw .unprintable }
        let (path, query) = written
        for index in added.indices where added[index].utf8.contains(where: { !allowed.contains($0) }) {
            added[index] = Self.encoded(added[index], allowing: allowed)
        }
        self = try .relative(path.segments.isEmpty ? added : path.segments + added, isAbsolute: true, query: query)
    }

    static func relative(
        _ segments: [Swift.String],
        isAbsolute: Bool,
        query: IETF.RFC.`3986`.URI.Query?
    ) throws(HTTP.Router.Error) -> Self {
        let path: IETF.RFC.`3986`.URI.Path
        do throws(IETF.RFC.`3986`.URI.Path.Error) {
            path = try IETF.RFC.`3986`.URI.Path.init(segments: segments, root: isAbsolute ? .rooted : .unrooted)
        } catch {
            throw .unprintable
        }
        return .origin(path: path, query: query)
    }

    static func decoded(_ raw: Swift.String) -> Swift.String {
        guard raw.utf8.contains(UInt8(ascii: "%")) else { return raw }
        return Swift.String(decoding: IETF.RFC.`3986`.percentDecode(Array(raw.utf8)), as: UTF8.self)
    }

    static func encoded(_ value: Swift.String, allowing allowed: IETF.RFC.`3986`.ByteSet) -> Swift.String {
        guard value.utf8.contains(where: { !allowed.contains($0) }) else { return value }
        return Swift.String(decoding: IETF.RFC.`3986`.percentEncode(Array(value.utf8), allowing: allowed), as: UTF8.self)
    }

    static func decoded(query raw: Swift.String) -> Swift.String {
        guard raw.utf8.contains(UInt8(ascii: "+")) else { return decoded(raw) }
        return decoded(Swift.String(decoding: raw.utf8.map { $0 == UInt8(ascii: "+") ? UInt8(ascii: " ") : $0 }, as: UTF8.self))
    }

    static func encoded(query value: Swift.String, allowing allowed: IETF.RFC.`3986`.ByteSet) -> Swift.String {
        encoded(value, allowing: allowed.subtracting(IETF.RFC.`3986`.ByteSet(ascii: "+")))
    }
}
