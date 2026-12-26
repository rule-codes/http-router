#if Multipart && Form
    public import Form
    public import HTTP
    public import HTTP_Router

    extension HTTP.Body.Multipart {

        public protocol Upload {

            associatedtype Values: Form::Form.Coded

            var values: Values { get }

            var files: [String: [HTTP.Body.Multipart.File]] { get }

            init?(values: Values, files: [String: [HTTP.Body.Multipart.File]])

            static var contentTypes: [String: String] { get }
        }
    }

    extension HTTP.Body.Multipart.Upload {

        public static var contentTypes: [String: String] { [:] }
    }
#endif
