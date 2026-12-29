#if Stream && Interface && JSON && AmazonEventStream && XML
    import Amazon_Event_Stream
    import Byte
    import HTTP
    import HTTP_Router_Reply
    import IANA_Media_Types
    import IETF_RFC_4648
    import IETF_RFC_9110
    import XML

    extension HTTP.Reply.Stream.Layout {

        func markup(_ message: Amazon.EventStream.Message) throws(XML::XML.Error) -> [XML::XML] {
            var members: [XML::XML] = []
            for name in headers {
                if let value = message[name] { members.append(.element(try Self.name(name), text: Self.text(value))) }
            }
            switch payload {
            case .bytes(let name): members.append(.element(try Self.name(name), text: IETF.RFC.`4648`.Base64.Bytes(bytes: message.payload).text))
            case .text(let name): members.append(.element(try Self.name(name), text: Self.text(message.payload)))
            case .whole where message.payload.isEmpty, .value where message.payload.isEmpty: break
            case .value: members.append(try XML::XML.parse(message.payload.map(\.bitPattern)).root)
            case .whole: members += try XML::XML.parse(message.payload.map(\.bitPattern)).root.children()
            }
            return members
        }

        func event(_ event: XML::XML) throws(XML::XML.Error) -> Amazon.EventStream.Event {
            let held = headers.compactMap { name in
                event[name].optional.map { Amazon.EventStream.Header(name, .text(Swift.String($0))) }
            }
            let (type, content): (HTTP.MediaType?, [Byte])
            switch payload {
            case .bytes(let name):
                (type, content) = (.octetStream, try Self.bytes(event[name].optional.map { Swift.String($0) } ?? "", of: name))

            case .text(let name):
                (type, content) = (.plain, Self.bytes(event[name].optional.map { Swift.String($0) } ?? ""))

            case .value(let name):
                if let value = event[name].optional {
                    (type, content) = (.xml, Self.bytes(try value.serialize()))
                } else {
                    (type, content) = (nil, [])
                }

            case .whole:
                let rest = event.children().filter { !headers.contains($0.element.name) }
                if rest.isEmpty {
                    (type, content) = (nil, [])
                } else {
                    let whole = XML::XML.element(try Self.name(event.element.name), children: rest)
                    (type, content) = (.xml, Self.bytes(try whole.serialize()))
                }
            }
            return .event(event.element.name, contentType: type, headers: held, payload: content)
        }

        static func name(_ text: Swift.String) throws(XML::XML.Error) -> W3C.XML.Name {
            do throws(W3C.XML.Name.Error) {
                return try W3C.XML.Name(text)
            } catch {
                throw .name(error)
            }
        }

        private static func bytes(_ text: Swift.String, of name: Swift.String) throws(XML::XML.Error) -> [Byte] {
            do throws(IETF.RFC.`4648`.Base64.Bytes.Error) {
                return try IETF.RFC.`4648`.Base64.Bytes(text).bytes
            } catch {
                throw .typeMismatch(expected: "padded Base64 text", got: name)
            }
        }

        private static func text(_ value: Amazon.EventStream.Header.Value) -> Swift.String {
            switch value {
            case .flag(let flag): "\(flag)"
            case .byte(let number): "\(number)"
            case .short(let number): "\(number)"
            case .integer(let number): "\(number)"
            case .long(let number): "\(number)"
            case .bytes(let bytes): IETF.RFC.`4648`.Base64.Bytes(bytes: bytes).text
            case .text(let text): text
            case .timestamp(let milliseconds): "\(Double(milliseconds) / 1000)"
            case .uuid(let uuid): "\(uuid)"
            }
        }
    }
#endif
