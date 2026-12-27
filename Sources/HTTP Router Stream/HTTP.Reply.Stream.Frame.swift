#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    import HTTP
    import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        enum Frame {

            case text(Swift.String, named: Swift.String?)

            #if AmazonEventStream
                case message(Amazon.EventStream.Event)
            #endif

            case broken
        }
    }
#endif
