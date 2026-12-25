#if Stream && Interface && JSON && AmazonEventStream
    import HTTP
    import HTTP_Router_Reply
    import IETF_RFC_9110

    extension HTTP.Reply.Stream {

        static let errorType = HTTP.Field.Name(unchecked: "x-amzn-errortype")
    }
#endif
