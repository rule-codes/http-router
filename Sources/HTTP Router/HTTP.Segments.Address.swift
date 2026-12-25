public import Coder
public import HTTP
import IETF_RFC_3986
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Segments {

    public struct Address<Wrapped: LosslessStringConvertible>: Sendable {

        public init() {}
    }
}

extension HTTP.Segments.Address: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Wrapped

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Wrapped {
        guard let (path, query) = input.target.remaining, !path.segments.isEmpty else { throw .mismatch }
        var text = path.segments.joined(separator: "/")
        if let query { text += "?" + query.rawValue }
        guard let value = Wrapped(text) else { throw .refused(.path(of: input, expected: "\(Wrapped.self)")) }
        input.target = try .relative([], isAbsolute: path.isAbsolute, query: nil)
        return value
    }

    public func serialize(_ output: Wrapped, into buffer: inout Buffer) throws(Failure) {
        let text = output.description
        let mark = text.utf8.firstIndex(of: UInt8(ascii: "?"))
        let segments = text[..<(mark ?? text.endIndex)]
            .split(separator: "/", omittingEmptySubsequences: false)
            .map { Self.escaped($0, allowing: .pathSegment) }
        let escapes = IETF.RFC.`3986`.ByteSet(ascii: "%")
        try buffer.target.append(contentsOf: segments, allowing: .pathSegment.union(escapes))
        guard let mark else { return }
        let (path, earlier) = buffer.target.written
        var added = Self.escaped(text[text.utf8.index(after: mark)...], allowing: .query)
        if let earlier { added = earlier.rawValue + "&" + added }
        let query: IETF.RFC.`3986`.URI.Query
        do throws(IETF.RFC.`3986`.URI.Query.Error) {
            query = try IETF.RFC.`3986`.URI.Query(added)
        } catch {
            throw .unprintable
        }
        buffer.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: query)
    }

    private static func escaped(_ text: Substring, allowing allowed: IETF.RFC.`3986`.ByteSet) -> Swift.String {
        let bytes = Array(text.utf8)
        var escaped: [UInt8] = []
        escaped.reserveCapacity(bytes.count)
        for (index, byte) in bytes.enumerated() {
            let isEscape =
                byte == UInt8(ascii: "%") && index + 2 < bytes.count
                && IETF.RFC.`3986`.Grammar.isHexDigit(bytes[index + 1])
                && IETF.RFC.`3986`.Grammar.isHexDigit(bytes[index + 2])
            if isEscape || allowed.contains(byte) {
                escaped.append(byte)
            } else {
                escaped += IETF.RFC.`3986`.percentEncode(CollectionOfOne(byte), allowing: allowed)
            }
        }
        return Swift.String(decoding: escaped, as: UTF8.self)
    }
}
