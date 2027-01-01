#if Stream && Interface && JSON && AmazonEventStream
    import Amazon_Event_Stream
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Reply
    import IETF_RFC_9110
    import JSON
    #if XML
        import XML
    #endif

    extension HTTP.Reply.Stream.Parts {

        typealias Layout = HTTP.Reply.Stream.Layout

        func read(_ name: Swift.String, _ message: Amazon.EventStream.Message, _ layout: Layout) throws(HTTP.Router.Error) -> Part {
            switch form {
            case .json(let coding):
                do throws(JSON::JSON.Error) {
                    return try coding.read(.object([(name, try layout.json(message))]))
                } catch {
                    throw .malformed
                }

            case .bytes: throw .malformed

            #if XML
                case .markup(let coder):
                    do throws(XML::XML.Error) {
                        return try coder.read(.element("part", children: [.element(try Layout.name(name), children: try layout.markup(message))]))
                    } catch {
                        throw .malformed
                    }
            #endif
            }
        }

        func event(_ part: Part, _ layouts: [Swift.String: Layout]) throws(HTTP.Router.Error) -> Amazon.EventStream.Event {
            switch form {
            case .json(let coding):
                do throws(JSON::JSON.Error) {
                    guard let member = try coding.write(part).object?.first else { throw .unknown }
                    return try (layouts[member.key] ?? Layout()).event(member.key, member.value)
                } catch {
                    throw .unprintable
                }

            case .bytes: throw .unprintable

            #if XML
                case .markup(let coder):
                    do throws(XML::XML.Error) {
                        guard let event = try coder.element(part, as: "part").children().first else { throw .empty }
                        return try (layouts[event.element.name] ?? Layout()).event(event)
                    } catch {
                        throw .unprintable
                    }
            #endif
            }
        }

        func refusal(_ code: Swift.String, message: Swift.String) throws(HTTP.Router.Error) -> HTTP.Router.Response {
            switch form {
            case .json, .bytes: return Self.refusal(code, Layout.bytes(JSON::JSON.object([("message", .string(message))]).serialize()))

            #if XML
                case .markup:
                    let error = XML::XML.element("Error", children: [.element("Code", text: code), .element("Message", text: message)])
                    let content: Swift.String
                    do throws(XML::XML.Error) {
                        content = try error.serialize()
                    } catch {
                        throw .unprintable
                    }
                    return Self.refusal(code, Layout.bytes(content))
            #endif
            }
        }

        static func refusal(_ type: Swift.String, _ content: [Byte]) -> HTTP.Router.Response {
            .init(
                status: .internalServerError,
                headers: [HTTP.Field(name: HTTP.Reply.Stream.errorType, value: .init(unchecked: type))],
                content: content
            )
        }
    }
#endif
