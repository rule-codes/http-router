#if Either
    public import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP {

        public static func refusal<Reason: Coding>(
            _ status: HTTP.Status,
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            .init(HTTP.Reply.Status(status, HTTP.Content(reason)))
        }

        // swift-linter:disable:next compound identifier
        // REASON: the arm has the name of its status, 400 Bad Request (RFC 9110, section 15.5.1), as `IETF.RFC.`9110`.Status.badRequest` has it; one status has one word.
        public static func badRequest<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.badRequest, reason)
        }

        public static func unauthorized<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.unauthorized, reason)
        }

        public static func forbidden<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.forbidden, reason)
        }

        // swift-linter:disable:next compound identifier
        // REASON: the arm has the name of its status, 404 Not Found (RFC 9110, section 15.5.5), as `IETF.RFC.`9110`.Status.notFound` has it; one status has one word.
        public static func notFound<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.notFound, reason)
        }

        public static func conflict<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.conflict, reason)
        }

        // swift-linter:disable:next compound identifier
        // REASON: the arm has the name of its status, 422 Unprocessable Content (RFC 9110, section 15.5.21), as `IETF.RFC.`9110`.Status.unprocessableContent` has it; one status has one word.
        public static func unprocessableContent<Reason: Coding>(
            _ reason: Reason
        ) -> HTTP.Reply.Refusal<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Reason>>>
        where
            Reason.Input == ArraySlice<Byte>,
            Reason.Output: Swift.Error,
            Reason.Buffer == [Byte]
        {
            HTTP.refusal(.unprocessableContent, reason)
        }
    }

    extension HTTP {

        public static func reply<Body: Coding>(
            @HTTP.Reply.Builder _ body: () -> Body
        ) -> Body
        where
            Body.Input == HTTP.Router.Response,
            Body.Buffer == HTTP.Router.Response,
            Body.Failure == HTTP.Router.Error
        {
            body()
        }
    }

    extension HTTP {

        public static func success<Value: Coding>(
            _ status: HTTP.Status,
            _ value: Value
        ) -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Value>>>
        where
            Value.Input == ArraySlice<Byte>,
            Value.Buffer == [Byte]
        {
            .init(HTTP.Reply.Status(status, HTTP.Content(value)))
        }

        public static func success(
            _ status: HTTP.Status
        ) -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Reply.Empty>> {
            .init(HTTP.Reply.Status(status, HTTP.Reply.Empty()))
        }

        public static func ok<Value: Coding>(
            _ value: Value
        ) -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Value>>>
        where
            Value.Input == ArraySlice<Byte>,
            Value.Buffer == [Byte]
        {
            HTTP.success(.ok, value)
        }

        public static func ok() -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Reply.Empty>> {
            HTTP.success(.ok)
        }

        public static func created<Value: Coding>(
            _ value: Value
        ) -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Value>>>
        where
            Value.Input == ArraySlice<Byte>,
            Value.Buffer == [Byte]
        {
            HTTP.success(.created, value)
        }

        public static func created() -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Reply.Empty>> {
            HTTP.success(.created)
        }

        public static func accepted<Value: Coding>(
            _ value: Value
        ) -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Content<HTTP.Router.Response, Value>>>
        where
            Value.Input == ArraySlice<Byte>,
            Value.Buffer == [Byte]
        {
            HTTP.success(.accepted, value)
        }

        public static func accepted() -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Reply.Empty>> {
            HTTP.success(.accepted)
        }

        // swift-linter:disable:next compound identifier
        // REASON: the arm has the name of its status, 204 No Content (RFC 9110, section 15.3.5), as `IETF.RFC.`9110`.Status.noContent` has it; one status has one word.
        public static func noContent() -> HTTP.Reply.Success<HTTP.Reply.Status<HTTP.Reply.Empty>> {
            HTTP.success(.noContent)
        }
    }
#endif
