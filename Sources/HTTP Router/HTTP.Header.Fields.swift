public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Header {

    public struct Fields<Message: HTTP.Message.`Protocol`>: Sendable, Hashable {

        public let prefix: Swift.String

        public init(prefixed prefix: Swift.String) {
            self.prefix = prefix
        }
    }
}

extension HTTP.Header.Fields: Parsing, Serializing, Coding {

    public typealias Input = Message

    public typealias Output = [HTTP.Field]

    public typealias Buffer = Message

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public borrowing func parse(_ input: inout Input) throws(Failure) -> [HTTP.Field] {
        let prefix = self.prefix.lowercased()
        var taken: [HTTP.Field] = []
        var names: [HTTP.Field.Name] = []
        for field in input.headers {
            let name = field.name.description
            guard name.lowercased().hasPrefix(prefix), name.count > prefix.count else { continue }
            do throws(HTTP.Field.Name.Error) {
                taken.append(HTTP.Field(name: try HTTP.Field.Name(Swift.String(name.dropFirst(prefix.count))), value: field.value))
            } catch {
                throw .malformed
            }
            names.append(field.name)
        }
        for name in names {
            input.headers.remove(name)
        }
        return taken
    }

    public func serialize(_ output: [HTTP.Field], into buffer: inout Buffer) throws(Failure) {
        for field in output {
            do throws(HTTP.Field.Name.Error) {
                buffer.headers.append(HTTP.Field(name: try HTTP.Field.Name(prefix + field.name.description), value: field.value))
            } catch {
                throw .unprintable
            }
        }
    }
}
