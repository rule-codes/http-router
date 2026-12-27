#if Stream && Interface && JSON && AmazonEventStream
    import Amazon_Event_Stream
    import Byte
    import HTTP
    import HTTP_Router_Reply
    import IANA_Media_Types
    import IETF_RFC_4648
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON

    extension HTTP.Reply.Stream.Layout {

        func json(_ message: Amazon.EventStream.Message) throws(JSON::JSON.Error) -> JSON::JSON {
            var members: [(Swift.String, JSON::JSON)] = []
            for name in headers {
                if let value = message[name] { members.append((name, Self.json(value))) }
            }
            switch payload {
            case .bytes(let name): members.append((name, .string(IETF.RFC.`4648`.Base64.Bytes(bytes: message.payload).text)))
            case .text(let name): members.append((name, .string(Self.text(message.payload))))
            case .value(let name): members.append((name, try .parse(Self.text(message.payload))))

            case .whole where message.payload.isEmpty: break

            case .whole:
                let whole = try JSON::JSON.parse(Self.text(message.payload))
                guard let object = whole.object else { throw .typeMismatch(expected: "an object", got: whole.serialize()) }
                members += object.map { ($0.key, $0.value) }
            }
            return .object(members)
        }

        func event(_ name: Swift.String, _ json: JSON::JSON) throws(JSON::JSON.Error) -> Amazon.EventStream.Event {
            var held: [Amazon.EventStream.Header] = []
            for name in headers {
                if let value = try Self.value(json[name]) { held.append(.init(name, value)) }
            }
            let (type, content): (HTTP.MediaType, [Byte])
            switch payload {
            case .bytes(let name):
                (type, content) = (.octetStream, try Self.bytes(json[name]))

            case .text(let name):
                (type, content) = (.plain, Self.bytes(try Swift.String.coder.parse(json: json[name])))

            case .value(let name):
                (type, content) = (.json, Self.bytes(json[name].serialize()))

            case .whole:
                let rest = (json.object ?? []).filter { !headers.contains($0.key) }.map { ($0.key, $0.value) }
                (type, content) = (.json, Self.bytes(JSON::JSON.object(rest).serialize()))
            }
            return .event(name, contentType: type, headers: held, payload: content)
        }

        static func text(_ bytes: [Byte]) -> Swift.String { Swift.String(decoding: bytes.map(\.bitPattern), as: UTF8.self) }

        static func bytes(_ text: Swift.String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }

        private static func bytes(_ json: JSON::JSON) throws(JSON::JSON.Error) -> [Byte] {
            guard !json.isNull else { return [] }
            let text = try Swift.String.coder.parse(json: json)
            do throws(IETF.RFC.`4648`.Base64.Bytes.Error) {
                return try IETF.RFC.`4648`.Base64.Bytes(text).bytes
            } catch {
                throw .typeMismatch(expected: "padded Base64 text", got: text)
            }
        }

        private static func json(_ value: Amazon.EventStream.Header.Value) -> JSON::JSON {
            switch value {
            case .flag(let flag): .bool(flag)
            case .byte(let number): .number(number)
            case .short(let number): .number(number)
            case .integer(let number): .number(number)
            case .long(let number): .number(number)
            case .bytes(let bytes): .string(IETF.RFC.`4648`.Base64.Bytes(bytes: bytes).text)
            case .text(let text): .string(text)
            case .timestamp(let milliseconds): .number(Double(milliseconds) / 1000) ?? .number(milliseconds / 1000)
            case .uuid(let uuid): .string("\(uuid)")
            }
        }

        private static func value(_ json: JSON::JSON) throws(JSON::JSON.Error) -> Amazon.EventStream.Header.Value? {
            if let flag = json.value.bool { return .flag(flag) }
            if let text = json.value.string { return .text(text) }
            guard let number = json.value.number else { return nil }
            if let whole = number.int64 { return .long(whole) }
            guard let milliseconds = Int64(exactly: (number.double * 1000).rounded()) else {
                throw .typeMismatch(expected: "a moment in seconds that fits 64 bits of milliseconds", got: json.serialize())
            }
            return .timestamp(milliseconds: milliseconds)
        }
    }
#endif
