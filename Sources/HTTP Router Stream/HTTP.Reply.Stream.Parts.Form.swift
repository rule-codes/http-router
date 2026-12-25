#if Stream && Interface && JSON
    import HTTP
    import HTTP_Router_Reply
    import JSON
    #if XML
        import XML
    #endif

    extension HTTP.Reply.Stream.Parts {

        enum Form: Sendable {

            case json(
                read: @Sendable (JSON::JSON) throws(JSON::JSON.Error) -> Part,
                write: @Sendable (Part) throws(JSON::JSON.Error) -> JSON::JSON
            )

            #if XML
                case markup(XML::XML.Coder<Part>)
            #endif
        }
    }
#endif
