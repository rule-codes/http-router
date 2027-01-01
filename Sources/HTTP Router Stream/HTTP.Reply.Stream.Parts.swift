#if Stream && Interface && JSON
    public import Byte
    public import HTTP
    public import HTTP_Router_Reply
    public import JSON
    #if XML
        public import XML
    #endif

    extension HTTP.Reply.Stream {

        public struct Parts<Part>: Sendable {

            let form: Form
        }
    }

    extension HTTP.Reply.Stream.Parts where Part: JSON::JSON.Coded & Sendable {

        public static var json: Self { .init(form: .json(HTTP.Reply.Stream.Coded<Part>.self)) }
    }

    extension HTTP.Reply.Stream.Parts where Part == [Byte] {

        public static var bytes: Self { .init(form: .bytes(read: { $0 }, write: { $0 })) }
    }

    #if XML
        extension HTTP.Reply.Stream.Parts {

            public static func markup(_ coder: XML::XML.Coder<Part>) -> Self { .init(form: .markup(coder)) }
        }
    #endif
#endif
