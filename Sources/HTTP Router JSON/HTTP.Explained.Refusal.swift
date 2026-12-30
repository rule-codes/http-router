#if JSON && Interface
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import JSON

    extension HTTP.Explained {

        @frozen public struct Refusal: Swift.Hashable, Sendable {
            public init() {}
        }
    }

    extension HTTP.Explained.Refusal: Coding {

        public typealias Input = HTTP.Router.Response

        public typealias Output = HTTP.Explained<Detail>

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> HTTP.Explained<Detail> {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            let content = input.content ?? []
            var explanation: Detail?
            if !content.isEmpty {
                do throws(JSON::JSON.Error) {
                    explanation = try Detail.coder.parse(content.span)
                } catch {
                    explanation = nil
                }
            }
            input.content = nil
            return .refused(input.status, code: explanation?.code, reason: explanation?.reason, content: content)
        }

        public func serialize(
            _ output: HTTP.Explained<Detail>,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            guard case .refused(let status, let code, let reason, let content) = output else { throw .unprintable }
            buffer.status = status
            guard content.isEmpty, code != nil || reason != nil else {
                buffer.content = content.isEmpty ? nil : content
                return
            }
            var text: [UInt8] = []
            do throws(JSON::JSON.Error) {
                try Detail.coder.serialize(Detail(code: code, reason: reason), into: &text)
            } catch {
                throw .unprintable
            }
            buffer.content = text.map(Byte.init(bitPattern:))
        }
    }
#endif
