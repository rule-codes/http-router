#if Foundation
    public import Byte
    import Foundation
    public import HTTP
    public import HTTP_Router
    import IANA_Media_Types
    public import JSON
    public import JSON_Foundation_Integration
    public import IETF_RFC_9110

    extension HTTP.Body.Foundation {

        public struct JSON<Value: Swift.Codable>: Sendable {

            public init(_ type: Value.Type = Value.self) {}
        }
    }

    extension HTTP.Body.Foundation.JSON: HTTP.Body.Coder.`Protocol` {

        public typealias Input = [Byte]

        public typealias Output = Value

        public typealias Buffer = [Byte]

        public typealias Failure = JSON::JSON.Foundation.Error

        public typealias Body = Never

        public static var contentType: HTTP.MediaType { .json }

        public func parse(_ input: inout [Byte]) throws(Failure) -> Value {
            let value: Value
            do throws(Swift.DecodingError) {
                value = try JSON::JSON.Foundation.decode(Value.self, from: Data(input.map(\.bitPattern)))
            } catch {
                throw .decoding(error)
            }
            input = []
            return value
        }

        public func serialize(_ output: Value, into buffer: inout [Byte]) throws(Failure) {
            do throws(Swift.EncodingError) {
                buffer.append(contentsOf: try JSON::JSON.Foundation.encode(output).map(Byte.init(bitPattern:)))
            } catch {
                throw .encoding(error)
            }
        }
    }

    extension HTTP.Body.Foundation.JSON: Swift.Equatable where Value: Swift.Equatable {}
    extension HTTP.Body.Foundation.JSON: Swift.Hashable where Value: Swift.Hashable {}
#endif
