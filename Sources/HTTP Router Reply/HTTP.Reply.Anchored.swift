#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    import Serializer

    extension HTTP.Reply {

        public struct Anchored<Page: Coding, Anchor: Coding>
        where
            Page.Input == HTTP.Router.Request,
            Page.Buffer == HTTP.Router.Request,
            Page.Output: Copyable & Escapable,
            Page.Failure == HTTP.Router.Error,
            Anchor.Input == IETF.RFC.`3986`.URI.Fragment?,
            Anchor.Buffer == IETF.RFC.`3986`.URI.Fragment?,
            Anchor.Output: Copyable & Escapable,
            Anchor.Failure == HTTP.Router.Error
        {
            public let status: HTTP.Status

            public let page: Page

            public let anchor: Anchor

            public init(_ status: HTTP.Status = .seeOther, to page: Page, at anchor: Anchor) {
                self.status = status
                self.page = page
                self.anchor = anchor
            }
        }
    }

    extension HTTP.Reply.Anchored: Sendable where Page: Sendable, Anchor: Sendable {}

    extension HTTP.Reply.Anchored: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = (page: Page.Output, anchor: Anchor.Output)

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Output {
            guard input.status == status else {
                throw .mismatch
            }
            guard let location = input.headers[.location].first else {
                throw .malformed
            }
            let text = location.text
            let mark = text.utf8.firstIndex(of: UInt8(ascii: "#"))
            let target: HTTP.Target
            var fragment: IETF.RFC.`3986`.URI.Fragment?
            do {
                if let mark {
                    target = try HTTP.Target(text[..<mark])
                    fragment = try IETF.RFC.`3986`.URI.Fragment(text[text.utf8.index(after: mark)...])
                } else {
                    target = try HTTP.Target(text)
                }
            } catch {
                throw .malformed
            }
            let page = try page.call(for: HTTP.Router.Request(method: .get, target: target))
            let anchor = try anchor.parse(&fragment)
            guard fragment == nil else {
                throw .mismatch
            }
            input.headers.remove(.location)
            return (page, anchor)
        }
    }

    extension HTTP.Reply.Anchored: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Output,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            guard let reference = try page.target(for: output.page).reference else {
                throw .unprintable
            }
            var fragment: IETF.RFC.`3986`.URI.Fragment?
            try anchor.serialize(output.anchor, into: &fragment)
            let location: HTTP.Field.Value
            do {
                location = try HTTP.Field.Value(fragment.map { "\(reference)#\($0)" } ?? reference)
            } catch {
                throw .unprintable
            }
            buffer.status = status
            buffer.headers.remove(.location)
            buffer.headers.append(HTTP.Field(name: .location, value: location))
            buffer.content = nil
        }
    }

    extension HTTP.Reply.Anchored: Coding {}

    extension HTTP.Reply.Anchored: Swift.Equatable where Page: Swift.Equatable, Anchor: Swift.Equatable {}
    extension HTTP.Reply.Anchored: Swift.Hashable where Page: Swift.Hashable, Anchor: Swift.Hashable {}
#endif
