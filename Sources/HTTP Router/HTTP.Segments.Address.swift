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
        let segments = (mark.map { text[..<$0] } ?? text[...])
            .split(separator: "/", omittingEmptySubsequences: false)
            .map { Self.escaped($0, allowing: .pathSegment) }
        let escapes = IETF.RFC.`3986`.ByteSet(ascii: "%")
        try buffer.target.append(contentsOf: segments, allowing: .pathSegment.union(escapes))
        guard let mark else { return }
        let (path, earlier) = buffer.target.written
        var added = Self.escaped(text[text.utf8.index(after: mark)...], allowing: .query)
        if let earlier { added = earlier.rawValue + "&" + added }
        let query = try HTTP.Target.printed { () throws(IETF.RFC.`3986`.URI.Query.Error) in try .init(added) }
        buffer.target = try .relative(path.segments, isAbsolute: path.isAbsolute, query: query)
    }

    private static func escaped(_ text: Substring, allowing allowed: IETF.RFC.`3986`.ByteSet) -> Swift.String {
        var rest = ArraySlice(text.utf8)
        var escaped: [UInt8] = []
        escaped.reserveCapacity(rest.count)
        while let byte = rest.popFirst() {
            if allowed.contains(byte) || (byte == UInt8(ascii: "%") && isEscape(rest)) {
                escaped.append(byte)
            } else {
                escaped += IETF.RFC.`3986`.percentEncode(CollectionOfOne(byte), allowing: allowed)
            }
        }
        return Swift.String(decoding: escaped, as: UTF8.self)
    }

    private static func isEscape(_ rest: ArraySlice<UInt8>) -> Swift.Bool {
        let digits = rest.prefix(2)
        return digits.count == 2 && digits.allSatisfy(IETF.RFC.`3986`.Grammar.isHexDigit)
    }
}

extension HTTP.Segments.Address: Swift.Equatable where Wrapped: Swift.Equatable {}
extension HTTP.Segments.Address: Swift.Hashable where Wrapped: Swift.Hashable {}
