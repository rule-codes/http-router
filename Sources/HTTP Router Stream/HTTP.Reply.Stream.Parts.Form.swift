#if Stream && Interface && JSON
    import Byte
    import HTTP
    import HTTP_Router_Reply
    import JSON
    #if XML
        import XML
    #endif

    extension HTTP.Reply.Stream.Parts {

        enum Form: Sendable {

            case json(any HTTP.Reply.Stream.Coding<Part>.Type)

            case bytes(
                read: @Sendable ([Byte]) -> Part,
                write: @Sendable (Part) -> [Byte]
            )

            #if XML
                case markup(XML::XML.Coder<Part>)
            #endif
        }
    }
#endif
