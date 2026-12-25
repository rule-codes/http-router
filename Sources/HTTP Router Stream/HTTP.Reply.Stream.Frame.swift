#if Stream && Interface && JSON
    import HTTP
    import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        struct Frame {

            let name: Swift.String?

            let text: Swift.String
        }
    }
#endif
