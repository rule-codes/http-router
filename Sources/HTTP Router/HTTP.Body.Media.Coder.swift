import Byte
public import Coder
public import HTTP
import IANA_Media_Types
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Body.Media {

    public struct Coder: Sendable, Hashable {

        public init() {}
    }
}

extension HTTP.Body.Media.Coder: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = HTTP.Body.Media

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> HTTP.Body.Media {
        var media = HTTP.Body.Media(input.content ?? [])
        if let field = input.headers[.contentType].first {
            do throws(HTTP.MediaType.Error) {
                media.contentType = try HTTP.MediaType(field.text)
            } catch {
                throw .mismatch
            }
        }
        input.content = nil
        return media
    }

    public func serialize(_ output: HTTP.Body.Media, into buffer: inout Buffer) throws(Failure) {
        let field: HTTP.Field
        do throws(HTTP.Field.Error) {
            field = try HTTP.Field(contentType: output.contentType)
        } catch {
            throw .unprintable
        }
        buffer.headers.remove(.contentType)
        buffer.headers.append(field)
        buffer.content = output.bytes
    }
}
