#if Stream && Interface && JSON
    #if AmazonEventStream
        import Amazon_Event_Stream
    #endif
    import Byte
    import HTTP
    import HTTP_Router_Reply

    extension HTTP.Reply.Stream {

        enum Frame {

            case text(Swift.String, named: Swift.String?)

            case name(Swift.String)

            case bytes([Byte])

            #if AmazonEventStream
                case message(Amazon.EventStream.Event, [Swift.String: Layout])
            #endif

            case broken
        }
    }
#endif
