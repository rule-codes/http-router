#if Bearer
    public import Coder
    public import HTTP
    public import IETF_RFC_6750
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP {

        public struct Bearer: Sendable, Hashable {

            public init() {}
        }
    }

    extension HTTP.Bearer: Parsing, Serializing, Coding {

        public typealias Input = HTTP.Router.Request

        public typealias Output = IETF.RFC.`6750`.Bearer

        public typealias Buffer = HTTP.Router.Request

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public borrowing func parse(_ input: inout Input) throws(Failure) -> IETF.RFC.`6750`.Bearer {
            guard let value = input.headers[.authorization].first else {
                throw .mismatch
            }
            let bearer: IETF.RFC.`6750`.Bearer
            do throws(IETF.RFC.`6750`.Bearer.Error) {
                bearer = try IETF.RFC.`6750`.Bearer.parse(from: value.text)
            } catch {
                throw .mismatch
            }
            input.headers.remove(.authorization)
            return bearer
        }

        public func serialize(_ output: IETF.RFC.`6750`.Bearer, into buffer: inout Buffer) throws(Failure) {
            buffer.headers.remove(.authorization)
            buffer.headers.append(
                IETF.RFC.`9110`.Field(name: .authorization, value: .init(unchecked: output.authorizationHeaderValue()))
            )
        }
    }
#endif
