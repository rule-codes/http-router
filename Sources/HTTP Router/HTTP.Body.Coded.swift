import Byte
public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body {

    public struct Coded<Coder: HTTP.Body.Coder.`Protocol`> {

        public let coder: Coder

        public init(_ coder: Coder) {
            self.coder = coder
        }
    }
}

extension HTTP.Body.Coded: Sendable where Coder: Sendable {}

extension HTTP.Body.Coded: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Coder.Output

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Coder.Output {
        guard var content = input.content else {
            throw .mismatch
        }
        var mediaType = coder.contentType
        if let field = input.headers[.contentType].first {
            let declared: HTTP.MediaType
            do throws(HTTP.MediaType.Error) {
                declared = try HTTP.MediaType(field.text)
            } catch {
                throw .mismatch
            }
            guard declared.type == mediaType.type, declared.subtype == mediaType.subtype else {
                throw .mismatch
            }
            mediaType = declared
        }
        let output: Coder.Output
        do throws(Coder.Failure) {
            output = try coder.decode(&content, as: mediaType)
        } catch {
            throw .malformed
        }
        input.content = nil
        return output
    }

    public func serialize(_ output: Coder.Output, into buffer: inout Buffer) throws(Failure) {
        var bytes: [Byte] = []
        let mediaType: HTTP.MediaType
        do throws(Coder.Failure) {
            mediaType = try coder.encode(output, into: &bytes)
        } catch {
            throw .unprintable
        }
        let field: HTTP.Field
        do throws(HTTP.Field.Error) {
            field = try HTTP.Field(contentType: mediaType)
        } catch {
            throw .unprintable
        }
        buffer.headers.remove(.contentType)
        buffer.headers.append(field)
        buffer.content = bytes
    }
}

extension HTTP.Body.Coded: Swift.Equatable where Coder: Swift.Equatable {}
extension HTTP.Body.Coded: Swift.Hashable where Coder: Swift.Hashable {}
