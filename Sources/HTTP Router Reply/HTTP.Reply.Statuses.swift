#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension HTTP.Reply {

        public struct Statuses<Value: Equatable> {

            public let values: KeyValuePairs<HTTP.Status, Value>

            public init(_ values: KeyValuePairs<HTTP.Status, Value>) {
                self.values = values
            }
        }
    }

    extension HTTP.Reply.Statuses: Sendable where Value: Sendable {}

    extension HTTP.Reply.Statuses: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Value

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Value {
            let status = input.status
            for index in values.indices where values[index].key == status {
                input.content = nil
                return values[index].value
            }
            throw .mismatch
        }
    }

    extension HTTP.Reply.Statuses: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Value,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            let value = copy output
            for index in values.indices where values[index].value == value {
                buffer.status = values[index].key
                buffer.content = nil
                return
            }
            throw .unprintable
        }
    }

    extension HTTP.Reply.Statuses: Coding {}
#endif
