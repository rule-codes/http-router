#if Either
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension HTTP.Reply {

        public struct Redirect<Page: Coding>
        where
            Page.Input == HTTP.Router.Request,
            Page.Buffer == HTTP.Router.Request,
            Page.Output: Copyable & Escapable,
            Page.Failure == HTTP.Router.Error
        {
            public let status: HTTP.Status

            public let page: Page

            public init(_ status: HTTP.Status = .seeOther, to page: Page) {
                self.status = status
                self.page = page
            }
        }
    }

    extension HTTP.Reply.Redirect: Parsing {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Page.Output

        public typealias Failure = HTTP.Router.Error

        public borrowing func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Page.Output {
            guard input.status == status else {
                throw .mismatch
            }
            guard let location = input.headers[.location].first else {
                throw .malformed
            }
            let target: HTTP.Target
            do throws(HTTP.Target.Error) {
                target = try HTTP.Target(location.text)
            } catch {
                throw .malformed
            }
            let output = try page.call(for: HTTP.Router.Request(method: .get, target: target))
            input.headers.remove(.location)
            return output
        }
    }

    extension HTTP.Reply.Redirect: Serializing {

        public typealias Buffer = HTTP.Router.Response

        public borrowing func serialize(
            _ output: borrowing Page.Output,
            into buffer: inout HTTP.Router.Response
        ) throws(HTTP.Router.Error) {
            guard let reference = try page.target(for: output).reference else {
                throw .unprintable
            }
            let location: HTTP.Field.Value
            do {
                location = try HTTP.Field.Value(reference)
            } catch {
                throw .unprintable
            }
            buffer.status = status
            buffer.headers.remove(.location)
            buffer.headers.append(HTTP.Field(name: .location, value: location))
            buffer.content = nil
        }
    }

    extension HTTP.Reply.Redirect: Coding {}

    extension HTTP {

        public static func redirect<Page: Coding>(
            to page: Page
        ) -> HTTP.Reply.Success<HTTP.Reply.Redirect<Page>>
        where
            Page.Input == HTTP.Router.Request,
            Page.Buffer == HTTP.Router.Request,
            Page.Output: Copyable & Escapable,
            Page.Failure == HTTP.Router.Error
        {
            .init(HTTP.Reply.Redirect(to: page))
        }
    }

    extension HTTP.Reply.Redirect: Swift.Sendable where Page: Swift.Sendable {}
    extension HTTP.Reply.Redirect: Swift.Equatable where Page: Swift.Equatable {}
    extension HTTP.Reply.Redirect: Swift.Hashable where Page: Swift.Hashable {}
#endif
